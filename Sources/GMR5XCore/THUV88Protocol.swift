import Foundation

/// Verified live wire-protocol driver for the **Rugged Radios GMR5-X** (firmware `B1.93`,
/// internal model ID `UV3X`, EEPROM header `UV-88`), which speaks the TYT **TH-UV88** protocol
/// at **57600 baud, 8N1** over a Kenwood 2-pin (K1) USB-serial cable.
///
/// Verified on real hardware (2026-12-31):
/// - Handshake: `FE FE EE EF E0 "UV88" FD` → 36-byte `FE FE EF EE E1 "UV3X..." 00 00 FD`
/// - Read mode: `FE FE EE EF E2 "UV88" FD` → `FE FE EF EE E6 00 FD`
/// - Block read: `FE FE EE EF EB <addr:4BE> <len:2BE> FD` → `FE FE EF EE E4 <addr:4> <len:2> <data> <csum> FD`
/// - Two consecutive full dumps (`0x22A0` / 8,864 bytes) matched byte-for-byte with 0 bad checksums.
///
/// Safety rules:
/// - Writes patch ONLY changed channel fields and bitmaps on top of the last read raw image so all
///   untouched bytes, calibration data, and unknown flags remain bit-for-bit intact.
/// - Skips `0x1680..<0x1940` on write, matching both the official programmer and CHIRP's `th_uv88`.
public actor THUV88Protocol: GMR5XProtocol {
    public static let baudRate = 57600
    public static let memorySize = 0x22A0   // 8,864 bytes
    public static let blockSize = 0x20      // 32 bytes
    public static let protectedWriteRange = 0x1680..<0x1940

    static let identFrame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xE0]) + Data("UV88".utf8) + Data([0xFD])
    static let enterReadFrame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xE2]) + Data("UV88".utf8) + Data([0xFD])
    static let enterWriteFrame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xE3]) + Data("UV88".utf8) + Data([0xFD])
    static let exitFrame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xE5]) + Data("UV88".utf8) + Data([0xFD])
    static let ackFrame = Data([0xFE, 0xFE, 0xEF, 0xEE, 0xE6, 0x00, 0xFD])

    public enum ProtocolError: Error, LocalizedError, Equatable {
        case badIdent(String)
        case badAck(String)
        case shortRead(address: Int, expected: Int, actual: Int)
        case badChecksum(address: Int)
        case noBaseImage
        case wrongImageSize(Int)

        public var errorDescription: String? {
            switch self {
            case let .badIdent(detail): "Unexpected radio identification response: \(detail)"
            case let .badAck(detail): "Radio rejected command: \(detail)"
            case let .shortRead(addr, exp, act): String(format: "Short read at 0x%04X (expected %d bytes, got %d).", addr, exp, act)
            case let .badChecksum(addr): String(format: "Checksum mismatch at block 0x%04X.", addr)
            case .noBaseImage: "Read from the radio first before writing so untouched calibration and factory bytes are preserved."
            case let .wrongImageSize(size): "Raw image size was \(size) bytes; expected \(THUV88Protocol.memorySize)."
            }
        }
    }

    public nonisolated let portPath: String
    public nonisolated let displayName: String
    public nonisolated let isSimulated = false
    public private(set) var lastModelID: String?
    public private(set) var baseImage: Data?

    public init(portPath: String) {
        self.portPath = portPath
        self.displayName = "GMR5-X (\((portPath as NSString).lastPathComponent))"
    }

    public func readCodeplug() async throws -> (codeplug: GMR5XCodeplug, rawImage: Data?) {
        let (image, modelID) = try await readRawImage()
        self.baseImage = image
        self.lastModelID = modelID
        let codeplug = try THUV88MemoryMap.decode(image, modelID: modelID)
        return (codeplug, image)
    }

    public func writeCodeplug(_ codeplug: GMR5XCodeplug) async throws {
        guard let base = baseImage else { throw ProtocolError.noBaseImage }
        let patched = try THUV88MemoryMap.encode(codeplug, onto: base)
        try await writeRawImage(patched)
        self.baseImage = patched
    }

    /// Reads the complete 8,864-byte raw EEPROM image with checksum verification on every 32-byte block.
    public func readRawImage() async throws -> (image: Data, modelID: String) {
        let port = RawSerialPort(path: portPath, baudRate: Self.baudRate)
        try await port.open()
        defer { Task { await port.close() } }

        do {
            let modelID = try await identify(port)
            await port.flush()
            try await port.write(Self.enterReadFrame)
            let ack = try await readExact(port, count: 7, timeoutMS: 2000)
            guard ack == Self.ackFrame else {
                throw ProtocolError.badAck("enter read mode returned \(ProbeExchange.hex(ack))")
            }

            var image = Data()
            image.reserveCapacity(Self.memorySize)
            for addr in stride(from: 0, to: Self.memorySize, by: Self.blockSize) {
                let req = Self.makeReadFrame(address: addr, length: Self.blockSize)
                try await port.write(req)
                let expectedLen = Self.blockSize + 13
                let resp = try await readExact(port, count: expectedLen, timeoutMS: 2000)
                guard resp.count == expectedLen else {
                    throw ProtocolError.shortRead(address: addr, expected: expectedLen, actual: resp.count)
                }
                guard resp.prefix(5) == Data([0xFE, 0xFE, 0xEF, 0xEE, 0xE4]), resp.last == 0xFD else {
                    throw ProtocolError.badAck("malformed read frame at \(String(format: "0x%04X", addr))")
                }
                let body = resp[5..<(resp.count - 2)]
                let gotChecksum = resp[resp.count - 2]
                guard gotChecksum == Self.checksum(Data(body)) else {
                    throw ProtocolError.badChecksum(address: addr)
                }
                image.append(contentsOf: resp[11..<(resp.count - 2)])
            }
            try? await port.write(Self.exitFrame)
            return (image, modelID)
        } catch {
            try? await port.write(Self.exitFrame)
            throw error
        }
    }

    /// Writes a full 8,864-byte image back to the radio, skipping `0x1680..<0x1940`.
    public func writeRawImage(_ image: Data) async throws {
        guard image.count == Self.memorySize else { throw ProtocolError.wrongImageSize(image.count) }
        let port = RawSerialPort(path: portPath, baudRate: Self.baudRate)
        try await port.open()
        defer { Task { await port.close() } }

        do {
            _ = try await identify(port)
            await port.flush()
            try await port.write(Self.enterWriteFrame)
            let ack = try await readExact(port, count: 7, timeoutMS: 2000)
            guard ack == Self.ackFrame else {
                throw ProtocolError.badAck("enter write mode returned \(ProbeExchange.hex(ack))")
            }

            for addr in stride(from: 0, to: Self.memorySize, by: Self.blockSize) {
                if Self.protectedWriteRange.contains(addr) { continue }
                let block = image[addr..<(addr + Self.blockSize)]
                let frame = Self.makeWriteFrame(address: addr, length: Self.blockSize, data: Data(block))
                try await port.write(frame)
                let reply = try await readExact(port, count: 7, timeoutMS: 2000)
                guard reply.prefix(7) == Self.ackFrame else {
                    throw ProtocolError.badAck("write rejected at \(String(format: "0x%04X", addr)): \(ProbeExchange.hex(reply))")
                }
            }
            try? await port.write(Self.exitFrame)
        } catch {
            try? await port.write(Self.exitFrame)
            throw error
        }
    }

    private func identify(_ port: RawSerialPort) async throws -> String {
        var lastResp = Data()
        for attempt in 0..<3 {
            if attempt > 0 {
                try? await Task.sleep(for: .milliseconds(600))
            }
            await port.flush()
            try await port.write(Self.identFrame)
            let resp = try await readExact(port, count: 36, timeoutMS: 1500)
            if resp.count == 36,
               resp.prefix(5) == Data([0xFE, 0xFE, 0xEF, 0xEE, 0xE1]),
               resp.last == 0xFD {
                let rawID = Data(resp[5..<(resp.count - 1)]).prefix { $0 != 0 }
                let model = String(decoding: rawID, as: UTF8.self)
                return model.isEmpty ? "UV3X" : model
            }
            lastResp = resp
        }
        throw ProtocolError.badIdent(lastResp.isEmpty ? "no response" : ProbeExchange.hex(lastResp))
    }

    private func readExact(_ port: RawSerialPort, count: Int, timeoutMS: Int32) async throws -> Data {
        var collected = Data()
        collected.reserveCapacity(count)
        let deadline = Date().addingTimeInterval(Double(timeoutMS) / 1000.0)
        while collected.count < count {
            let remaining = Int32(max(10, deadline.timeIntervalSinceNow * 1000.0))
            let chunk = try await port.read(maxBytes: count - collected.count, timeoutMS: remaining)
            if chunk.isEmpty { break }
            collected.append(contentsOf: chunk)
            if Date() >= deadline { break }
        }
        return collected
    }

    public static func makeReadFrame(address: Int, length: Int) -> Data {
        var frame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xEB])
        var addrBE = UInt32(address).bigEndian
        var lenBE = UInt16(length).bigEndian
        withUnsafeBytes(of: &addrBE) { frame.append(contentsOf: $0) }
        withUnsafeBytes(of: &lenBE) { frame.append(contentsOf: $0) }
        frame.append(0xFD)
        return frame
    }

    public static func makeWriteFrame(address: Int, length: Int, data: Data) -> Data {
        var payload = Data()
        var addrBE = UInt32(address).bigEndian
        var lenBE = UInt16(length).bigEndian
        withUnsafeBytes(of: &addrBE) { payload.append(contentsOf: $0) }
        withUnsafeBytes(of: &lenBE) { payload.append(contentsOf: $0) }
        payload.append(contentsOf: data)
        var frame = Data([0xFE, 0xFE, 0xEE, 0xEF, 0xE4])
        frame.append(contentsOf: payload)
        frame.append(checksum(payload))
        frame.append(0xFD)
        return frame
    }

    public static func checksum(_ data: Data) -> UInt8 {
        var sum = 0
        for b in data { sum = (sum + Int(b)) & 0xFF }
        return sum == 0 ? 0 : UInt8(256 - sum)
    }
}

/// Decodes and patches the 8,864-byte (`0x22A0`) `TH-UV88` / `UV3X` EEPROM memory map used by the
/// Rugged Radios GMR5-X. Preserves every untouched byte and flag bit on encode.
public enum THUV88MemoryMap {
    public static let channelBase = 0x0000
    public static let channelStride = 21
    public static let channelCount = 200
    public static let availBitmapBase = 0x1180
    public static let skipBitmapBase = 0x11A0
    public static let bitmapLength = 26
    public static let openNameBase = 0x1940
    public static let extraNameBase = 0x1960
    public static let extraNameStride = 10

    public static func decode(_ image: Data, modelID: String = "UV3X") throws -> GMR5XCodeplug {
        guard image.count == THUV88Protocol.memorySize else {
            throw THUV88Protocol.ProtocolError.wrongImageSize(image.count)
        }
        var channels: [GMR5XChannel] = []
        channels.reserveCapacity(channelCount)

        for index in 0..<channelCount {
            let number = index + 1
            let active = bitmapBit(image, base: availBitmapBase, channel: number)
            if !active {
                channels.append(.empty(number: number))
                continue
            }
            let off = channelBase + index * channelStride
            let rxRaw = readUInt32LE(image, at: off)
            let txRaw = readUInt32LE(image, at: off + 4)
            if rxRaw == 0 || rxRaw == 0xFFFF_FFFF {
                channels.append(.empty(number: number))
                continue
            }

            let rxFreq = Double(rxRaw) / 100_000.0
            let duplex: Duplex
            let offset: Double
            if txRaw == 0xFFFF_FFFF {
                duplex = .off
                offset = 0
            } else {
                let txFreq = Double(txRaw) / 100_000.0
                if abs(rxFreq - txFreq) < 0.00001 {
                    duplex = .none
                    offset = 0
                } else if abs(rxFreq - txFreq) > 25.0 {
                    duplex = .split
                    offset = txFreq
                } else if txFreq > rxFreq {
                    duplex = .plus
                    offset = txFreq - rxFreq
                } else {
                    duplex = .minus
                    offset = rxFreq - txFreq
                }
            }

            let rxToneWord = readUInt16LE(image, at: off + 8)
            let txToneWord = readUInt16LE(image, at: off + 10)
            let decodeInv = (txToneWord & 0x8000) != 0
            let encodeInv = (txToneWord & 0x4000) != 0
            let rxTone = decodeTone(rxToneWord & 0x0FFF, inverted: decodeInv)
            let txTone = decodeTone(txToneWord & 0x0FFF, inverted: encodeInv)

            let f1 = image[off + 12]
            let powerBits = (f1 >> 6) & 0x03
            let modeBits = (f1 >> 4) & 0x03
            let bLockBits = (f1 >> 2) & 0x03

            let power: PowerLevel = switch powerBits {
            case 2: .low
            case 1: .mid
            default: .high
            }
            // MODES = ['WFM', 'FM', 'NFM'] -> 0/1 map to wide, 2 maps to narrow.
            let bandwidth: Bandwidth = (modeBits == 2) ? .narrow : .wide
            let bcl = bLockBits != 0
            let skip = bitmapBit(image, base: skipBitmapBase, channel: number)

            let name6 = decodeASCII(image[(off + 15)..<(off + 21)])
            let extOff = extraNameBase + index * extraNameStride
            let ext10 = decodeASCII(image[extOff..<(extOff + extraNameStride)])
            let fullName = (name6 + ext10).trimmingCharacters(in: .whitespaces)

            channels.append(GMR5XChannel(
                number: number,
                name: fullName,
                rxFrequencyMHz: rxFreq,
                duplex: duplex,
                offsetMHz: offset,
                rxTone: rxTone,
                txTone: txTone,
                power: power,
                bandwidth: bandwidth,
                scanSkip: skip,
                busyLockout: bcl,
                notes: ""
            ))
        }

        let activeCount = channels.filter { !$0.isEmpty }.count
        return GMR5XCodeplug(
            channels: channels,
            settings: GMR5XSettings(),
            notes: "Read from GMR5-X (\(modelID)) via TH-UV88 protocol.",
            sourceDescription: "GMR5-X \(modelID) (\(activeCount) / \(channelCount) channels)"
        )
    }

    /// Patches channels and avail/skip bitmaps onto a copy of `base`, keeping all untouched bytes intact.
    public static func encode(_ codeplug: GMR5XCodeplug, onto base: Data) throws -> Data {
        guard base.count == THUV88Protocol.memorySize else {
            throw THUV88Protocol.ProtocolError.wrongImageSize(base.count)
        }
        var out = base
        for index in 0..<channelCount {
            let number = index + 1
            let ch = codeplug.channels[index]
            let off = channelBase + index * channelStride
            if ch.isEmpty {
                setBitmapBit(&out, base: availBitmapBase, channel: number, value: false)
                setBitmapBit(&out, base: skipBitmapBase, channel: number, value: false)
                continue
            }

            setBitmapBit(&out, base: availBitmapBase, channel: number, value: true)
            setBitmapBit(&out, base: skipBitmapBase, channel: number, value: ch.scanSkip)

            let rxVal = UInt32((ch.rxFrequencyMHz * 100_000.0).rounded())
            let txVal: UInt32 = if let tx = ch.effectiveTXFrequencyMHz {
                UInt32((tx * 100_000.0).rounded())
            } else {
                0xFFFF_FFFF
            }
            writeUInt32LE(&out, rxVal, at: off)
            writeUInt32LE(&out, txVal, at: off + 4)

            let existingRxWord = readUInt16LE(out, at: off + 8)
            let existingTxWord = readUInt16LE(out, at: off + 10)
            let (rxCode, rxInv) = encodeTone(ch.rxTone)
            let (txCode, txInv) = encodeTone(ch.txTone)
            let newRxWord = (existingRxWord & 0xF000) | (rxCode & 0x0FFF)
            var newTxWord = (existingTxWord & 0x3000) | (txCode & 0x0FFF)
            if rxInv { newTxWord |= 0x8000 }
            if txInv { newTxWord |= 0x4000 }
            writeUInt16LE(&out, newRxWord, at: off + 8)
            writeUInt16LE(&out, newTxWord, at: off + 10)

            var f1 = out[off + 12]
            let powerBits: UInt8 = switch ch.power {
            case .high: 0
            case .mid: 1
            case .low: 2
            }
            // Preserve WFM (0) vs FM (1) when staying wide; write 2 for narrow.
            let existingMode = (f1 >> 4) & 0x03
            let modeBits: UInt8 = (ch.bandwidth == .narrow) ? 2 : (existingMode == 2 ? 0 : existingMode)
            let bLockBits: UInt8 = ch.busyLockout ? max(1, (f1 >> 2) & 0x03) : 0
            f1 = (f1 & 0x03) | (powerBits << 6) | (modeBits << 4) | (bLockBits << 2)
            out[off + 12] = f1

            // Name: 6 bytes in channel record + 10 bytes in extra_name table, NUL-padded to match factory format.
            let bytes = Array(ch.name.utf8.prefix(16))
            for i in 0..<6 {
                out[off + 15 + i] = i < bytes.count ? bytes[i] : 0x00
            }
            let extOff = extraNameBase + index * extraNameStride
            for i in 0..<10 {
                out[extOff + i] = (i + 6) < bytes.count ? bytes[i + 6] : 0x00
            }
        }
        return out
    }

    // MARK: Helpers

    private static func decodeTone(_ raw12: UInt16, inverted: Bool) -> ToneSetting {
        if raw12 > 2600 || raw12 == 0 {
            return .none
        } else if raw12 > 511 {
            return .ctcss(Double(raw12) / 10.0)
        } else {
            // DCS codes are stored in raw binary whose octal representation matches the DCS number.
            let octal = String(raw12, radix: 8)
            guard let code = Int(octal) else { return .none }
            return .dcs(code, inverted ? .inverted : .normal)
        }
    }

    private static func encodeTone(_ tone: ToneSetting) -> (code: UInt16, inverted: Bool) {
        switch tone {
        case .none:
            return (0x0FFF, false)
        case let .ctcss(hz):
            return (UInt16((hz * 10.0).rounded()), false)
        case let .dcs(code, polarity):
            let oct = UInt16(String(code), radix: 8) ?? 0x0FFF
            return (oct, polarity == .inverted)
        }
    }

    private static func bitmapBit(_ data: Data, base: Int, channel: Int) -> Bool {
        let idx = channel - 1
        return ((data[base + idx / 8] >> (idx % 8)) & 1) != 0
    }

    private static func setBitmapBit(_ data: inout Data, base: Int, channel: Int, value: Bool) {
        let idx = channel - 1
        let byteIdx = base + idx / 8
        let mask = UInt8(1 << (idx % 8))
        if value {
            data[byteIdx] |= mask
        } else {
            data[byteIdx] &= ~mask
        }
    }

    private static func readUInt32LE(_ data: Data, at offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }

    private static func writeUInt32LE(_ data: inout Data, _ value: UInt32, at offset: Int) {
        data[offset] = UInt8(value & 0xFF)
        data[offset + 1] = UInt8((value >> 8) & 0xFF)
        data[offset + 2] = UInt8((value >> 16) & 0xFF)
        data[offset + 3] = UInt8((value >> 24) & 0xFF)
    }

    private static func readUInt16LE(_ data: Data, at offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func writeUInt16LE(_ data: inout Data, _ value: UInt16, at offset: Int) {
        data[offset] = UInt8(value & 0xFF)
        data[offset + 1] = UInt8((value >> 8) & 0xFF)
    }

    private static func decodeASCII(_ slice: Data.SubSequence) -> String {
        let cleaned = slice.prefix { $0 != 0 && $0 != 0xFF }
        return String(cleaned.map { b in
            (b >= 0x20 && b < 0x7F) ? Character(UnicodeScalar(b)) : " "
        })
    }
}
