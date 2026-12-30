import ArgumentParser
import Foundation
import GMR5XCore

@main
struct GMR5XProbeCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "gmr5xprobe",
        abstract: "Read-only serial prober and codeplug helper for the Rugged Radios GMR5-X.",
        subcommands: [Ports.self, Probe.self, DefaultCodeplug.self, CSVCheck.self]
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
