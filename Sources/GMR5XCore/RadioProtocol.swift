import Foundation

/// Contract for a verified GMR5-X wire protocol driver.
/// Live hardware stays safely gated behind `SimulatedRadioProtocol` until the real
/// GMR5-X EEPROM map is captured via `gmr5xprobe` once the USB-C K1 cable arrives.
public protocol GMR5XProtocol: Sendable {
    var displayName: String { get }
    var isSimulated: Bool { get }
    func readCodeplug() async throws -> (codeplug: GMR5XCodeplug, rawImage: Data?)
    func writeCodeplug(_ codeplug: GMR5XCodeplug) async throws
}

/// Offline in-memory radio implementation so the full Read → Backup → Edit → Diff → Write
/// workflow can be used and tested before the programming cable arrives.
public actor SimulatedRadioProtocol: GMR5XProtocol {
    public nonisolated let displayName = "Simulated GMR5-X"
    public nonisolated let isSimulated = true

    private var stored: GMR5XCodeplug

    public init(initial: GMR5XCodeplug = .factoryPreset()) {
        self.stored = initial
    }

    public func readCodeplug() async throws -> (codeplug: GMR5XCodeplug, rawImage: Data?) {
        try await Task.sleep(for: .milliseconds(250))
        var copy = stored
        copy.sourceDescription = "Simulated GMR5-X"
        let raw = try copy.encodeJSON()
        return (copy, raw)
    }

    public func writeCodeplug(_ codeplug: GMR5XCodeplug) async throws {
        try await Task.sleep(for: .milliseconds(300))
        var updated = codeplug
        updated.modifiedAt = Date()
        updated.sourceDescription = "Simulated GMR5-X"
        stored = updated
    }
}

/// A single read-only probe exchange, logged to JSONL just like `MacSDS`'s `sdscap`.
public struct ProbeExchange: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let baudRate: Int
    public let probeName: String
    public let txHex: String
    public let rxHex: String
    public let rxASCII: String

    public var gotReply: Bool { !rxHex.isEmpty }

    public init(baudRate: Int, probeName: String, tx: Data, rx: Data, timestamp: Date = Date()) {
        self.id = UUID()
        self.timestamp = timestamp
        self.baudRate = baudRate
        self.probeName = probeName
        self.txHex = Self.hex(tx)
        self.rxHex = Self.hex(rx)
        self.rxASCII = Self.ascii(rx)
    }

    public static func hex(_ data: Data) -> String {
        data.map { String(format: "%02x", $0) }.joined(separator: " ")
    }

    public static func ascii(_ data: Data) -> String {
        String(data.map { b in
            (b >= 0x20 && b < 0x7F) ? Character(UnicodeScalar(b)) : "."
        })
    }
}

/// Strictly read-only multi-baud handshake prober for identifying the GMR5-X's OEM clone protocol
/// when the USB-C K1 cable arrives. Never sends write/erase commands.
public enum ProtocolProbe {
    public struct ProbeSignature: Sendable {
        public let name: String
        public let bytes: Data

        public init(_ name: String, _ bytes: [UInt8]) {
            self.name = name
            self.bytes = Data(bytes)
        }
    }

    public static let defaultBaudRates = [9600, 19200, 38400, 57600, 115200]

    /// Common read-only identification handshakes across Baofeng / Wouxun / Anytone / Quansheng / TYT / BTECH platforms.
    public static let signatures: [ProbeSignature] = [
        .init("TYT TH-UV88 / GMR5-X", [0xFE, 0xFE, 0xEE, 0xEF, 0xE0, 0x55, 0x56, 0x38, 0x38, 0xFD]),
        .init("Baofeng UV-5R (old)", [0x50, 0xBB, 0xFF, 0x01, 0x25, 0x98, 0x4D]),
        .init("Baofeng UV-5R (new)", [0x50, 0xBB, 0xFF, 0x20, 0x12, 0x07, 0x25]),
        .init("Baofeng UV-82 / BF-F8", [0x50, 0xBB, 0xFF, 0x20, 0x14, 0x04, 0x13]),
        .init("Baofeng 17/21/5RM", [0x50, 0xBB, 0xFF, 0x20, 0x12, 0x07, 0x25]),
        .init("ASCII PROGRAM", Array("PROGRAM".utf8)),
        .init("ASCII PROGRAM\\r", Array("PROGRAM\r".utf8)),
        .init("Kenwood/TYT ID", [0x02, 0x50, 0x52, 0x4F, 0x47, 0x52, 0x41, 0x4D]),
        .init("Quansheng UV-K5 hello", [0xAB, 0xCD, 0x08, 0x00, 0x14, 0x05, 0x04, 0x00, 0x6A, 0x39, 0x57, 0x64, 0xDC, 0xBA]),
        .init("Wouxun/Retevis IDENT", [0x80, 0x49, 0x44, 0x45, 0x4E, 0x54]),
        .init("ACK check (0x06)", [0x06]),
    ]

    public static func run(
        portPath: String,
        baudRates: [Int] = defaultBaudRates,
        signatures: [ProbeSignature] = signatures,
        onExchange: (@Sendable (ProbeExchange) async -> Void)? = nil
    ) async throws -> [ProbeExchange] {
        let port = RawSerialPort(path: portPath, baudRate: baudRates.first ?? 9600)
        try await port.open()
        defer { Task { await port.close() } }

        var results: [ProbeExchange] = []
        for baud in baudRates {
            try await port.configure(baudRate: baud)
            for sig in signatures {
                await port.flush()
                try await port.write(sig.bytes)
                let rx = try await port.read(maxBytes: 128, timeoutMS: 350)
                let ex = ProbeExchange(baudRate: baud, probeName: sig.name, tx: sig.bytes, rx: rx)
                results.append(ex)
                if let onExchange { await onExchange(ex) }
            }
        }
        return results
    }

    public static func writeJSONL(_ exchanges: [ProbeExchange], to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        var lines: [String] = []
        for ex in exchanges {
            let data = try encoder.encode(ex)
            lines.append(String(decoding: data, as: UTF8.self))
        }
        let payload = lines.joined(separator: "\n") + (lines.isEmpty ? "" : "\n")
        try Data(payload.utf8).write(to: url, options: .atomic)
    }
}
