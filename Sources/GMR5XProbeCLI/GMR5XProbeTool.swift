import ArgumentParser
import Foundation
import GMR5XCore

@main
struct GMR5XProbeCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "gmr5xprobe",
        abstract: "Read-only serial prober and codeplug helper for the Rugged Radios GMR5-X.",
        subcommands: [Ports.self, Probe.self, Dump.self, Decode.self, DefaultCodeplug.self, CSVCheck.self]
    )

    struct Ports: ParsableCommand {
        static let configuration = CommandConfiguration(abstract: "List discovered serial ports.")

        func run() {
            let ports = RawSerialPort.availablePorts()
            if ports.isEmpty {
                print("No serial ports found.")
                return
            }
            for port in ports {
                let tag = port.isLikelyProgrammingCable ? " [USB-serial]" : ""
                print("\(port.path)\t\(port.chipsetLabel)\(tag)")
            }
        }
    }

    struct Probe: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Run strictly read-only OEM handshake probes on a connected GMR5-X."
        )

        @Argument(help: "Serial device path (e.g. /dev/cu.usbserial-...).") var port: String
        @Option(help: "Comma-separated baud rates to probe.") var baud: String = "9600,19200,38400,57600,115200"
        @Option(help: "Optional path to save full JSONL transcript.") var log: String?

        func run() async throws {
            let rates = baud.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard !rates.isEmpty else { throw ValidationError("Provide at least one valid baud rate.") }

            print("Probing \(port) at \(rates.map(String.init).joined(separator: ", ")) baud (read-only)…")
            let exchanges = try await ProtocolProbe.run(portPath: port, baudRates: rates) { ex in
                if ex.gotReply {
                    print("REPLY  \(ex.baudRate) baud [\(ex.probeName)] -> \(ex.rxHex)  (\(ex.rxASCII))")
                } else {
                    print("silent \(ex.baudRate) baud [\(ex.probeName)]")
                }
            }
            let hits = exchanges.filter(\.gotReply).count
            print("Done: \(hits)/\(exchanges.count) probes got a reply.")
            if let log {
                let url = URL(fileURLWithPath: log)
                try ProtocolProbe.writeJSONL(exchanges, to: url)
                print("Saved JSONL transcript: \(url.path)")
            }
        }
    }

    struct Dump: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Read a verified golden raw EEPROM image (8,864 bytes) from a connected GMR5-X (read-only)."
        )

        @Argument(help: "Serial device path (e.g. /dev/cu.usbserial-...).") var port: String
        @Argument(help: "Destination raw .bin file path.") var output: String

        func run() async throws {
            let proto = THUV88Protocol(portPath: port)
            print("Reading GMR5-X on \(port) at \(THUV88Protocol.baudRate) baud…")
            let (image, modelID) = try await proto.readRawImage()
            let url = URL(fileURLWithPath: output)
            try image.write(to: url, options: .atomic)
            let sha = GoldenBackupStore.sha256(of: image)
            print("Model ID: \(modelID)")
            print("Read \(image.count) bytes -> \(url.path)")
            print("SHA-256:  \(sha)")
        }
    }

    struct Decode: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Decode a raw 8,864-byte GMR5-X EEPROM dump and print populated channels."
        )

        @Argument(help: "Raw .bin EEPROM dump file.") var file: String
        @Option(help: "Optional output .gmr5x JSON codeplug path.") var output: String?

        func run() throws {
            let data = try Data(contentsOf: URL(fileURLWithPath: file))
            let codeplug = try THUV88MemoryMap.decode(data)
            let active = codeplug.populatedChannels
            print("Decoded \(active.count) active channels (of \(GMR5XChannel.maxChannels) slots).")
            for ch in active {
                let txText = ch.effectiveTXFrequencyMHz.map { GMRSBandPlan.formatFrequency($0) } ?? "RX-ONLY"
                let rxT = ch.rxTone.shortText.padding(toLength: 7, withPad: " ", startingAt: 0)
                let txT = ch.txTone.shortText.padding(toLength: 7, withPad: " ", startingAt: 0)
                let pwr = ch.power.rawValue.padding(toLength: 4, withPad: " ", startingAt: 0)
                let bw = (ch.bandwidth == .narrow ? "NFM" : "FM ").padding(toLength: 3, withPad: " ", startingAt: 0)
                print(String(format: "  CH %3d: %@ / %@  RX:%@ TX:%@  %@ %@  %@",
                             ch.number,
                             GMRSBandPlan.formatFrequency(ch.rxFrequencyMHz),
                             txText,
                             rxT,
                             txT,
                             pwr,
                             bw,
                             ch.name))
            }
            if let output {
                let url = URL(fileURLWithPath: output)
                try codeplug.encodeJSON().write(to: url, options: .atomic)
                print("Wrote codeplug JSON: \(url.path)")
            }
        }
    }

    struct DefaultCodeplug: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Write a factory-preset GMR5-X .gmr5x codeplug file."
        )

        @Argument(help: "Destination .gmr5x file path.") var output: String

        func run() throws {
            let codeplug = GMR5XCodeplug.factoryPreset()
            let data = try codeplug.encodeJSON()
            let url = URL(fileURLWithPath: output)
            try data.write(to: url, options: .atomic)
            print("Wrote \(codeplug.populatedChannels.count) channels to \(url.path)")
        }
    }

    struct CSVCheck: ParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Parse a CHIRP CSV file and check channels against FCC Part 95E GMRS rules."
        )

        @Argument(help: "CSV file to validate.") var file: String

        func run() throws {
            let text = try String(contentsOfFile: file, encoding: .utf8)
            let channels = try CHIRPCsv.parse(text)
            let issues = channels.flatMap(\.validationIssues)
            print("Parsed \(channels.count) channels; \(issues.count) validation issue(s).")
            for issue in issues {
                print("  [\(issue.severity.rawValue.uppercased())] CH \(issue.channelNumber): \(issue.message)")
            }
        }
    }
}
