import Foundation

/// Import and export channels in CHIRP CSV format so repeater lists and RT Systems exports
/// can move cleanly into and out of `MacGMR5X`.
public enum CHIRPCsv {
    public static let header = [
        "Location", "Name", "Frequency", "Duplex", "Offset", "Tone",
        "rToneFreq", "cToneFreq", "DtcsCode", "DtcsPolarity", "RxDtcsCode",
        "CrossMode", "Mode", "TStep", "Skip", "Power", "Comment",
    ]

    public enum CSVError: Error, LocalizedError, Equatable {
        case unreadableEncoding
        case emptyFile
        case missingColumn(String)

        public var errorDescription: String? {
            switch self {
            case .unreadableEncoding: "CSV file is not valid UTF-8 text."
            case .emptyFile: "CSV file is empty."
            case let .missingColumn(col): "CSV file is missing required column \"\(col)\"."
            }
        }
    }

    public static func export(_ channels: [GMR5XChannel]) -> String {
        var rows: [String] = [header.joined(separator: ",")]
        for ch in channels where !ch.isEmpty {
            let (toneMode, rTone, cTone, txDCS, rxDCS, polarity, crossMode) = encodeTones(rx: ch.rxTone, tx: ch.txTone)
            let duplexStr: String = switch ch.duplex {
            case .none: ""
            case .plus: "+"
            case .minus: "-"
            case .split: "split"
            case .off: "off"
            }
            let modeStr = ch.bandwidth == .narrow ? "NFM" : "FM"
            let powerStr: String = switch ch.power {
            case .low: "0.5W"
            case .mid: "2.5W"
            case .high: "5.0W"
            }
            let skipStr = ch.scanSkip ? "S" : ""
            let fields = [
                String(ch.number),
                escape(ch.name),
                String(format: "%.6f", ch.rxFrequencyMHz),
                duplexStr,
                String(format: "%.6f", ch.offsetMHz),
                toneMode,
                String(format: "%.1f", rTone),
                String(format: "%.1f", cTone),
                String(format: "%03d", txDCS),
                polarity,
                String(format: "%03d", rxDCS),
                crossMode,
                modeStr,
                "12.50",
                skipStr,
                powerStr,
                escape(ch.notes),
            ]
            rows.append(fields.joined(separator: ","))
        }
        return rows.joined(separator: "\n") + "\n"
    }

    public static func parse(_ text: String) throws -> [GMR5XChannel] {
        let rows = parseRows(text)
        guard let headerRow = rows.first, !headerRow.isEmpty else {
            throw CSVError.emptyFile
        }
        var colIndex: [String: Int] = [:]
        for (i, raw) in headerRow.enumerated() {
            colIndex[raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] = i
        }
        func require(_ name: String) throws -> Int {
            guard let idx = colIndex[name.lowercased()] else { throw CSVError.missingColumn(name) }
            return idx
        }
        let freqIdx = try require("Frequency")
        let locIdx = colIndex["location"]
        let nameIdx = colIndex["name"]
        let duplexIdx = colIndex["duplex"]
        let offsetIdx = colIndex["offset"]
        let toneIdx = colIndex["tone"]
        let rToneIdx = colIndex["rtonefreq"]
        let cToneIdx = colIndex["ctonefreq"]
        let dtcsIdx = colIndex["dtcscode"]
        let dtcsPolIdx = colIndex["dtcspolarity"]
        let rxDtcsIdx = colIndex["rxdtcscode"]
        let crossIdx = colIndex["crossmode"]
        let modeIdx = colIndex["mode"]
        let skipIdx = colIndex["skip"]
        let powerIdx = colIndex["power"]
        let commentIdx = colIndex["comment"]

        var result: [GMR5XChannel] = []
        var nextAutoNumber = 1

        for row in rows.dropFirst() {
            func field(_ idx: Int?) -> String {
                guard let idx, idx < row.count else { return "" }
                return row[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            let freqText = field(freqIdx)
            guard let freq = Double(freqText), freq > 0 else { continue }

            let number = Int(field(locIdx)) ?? nextAutoNumber
            nextAutoNumber = max(nextAutoNumber, number + 1)

            let duplex: Duplex = switch field(duplexIdx).lowercased() {
            case "+": .plus
            case "-": .minus
            case "split": .split
            case "off": .off
            default: .none
            }
            let offset = Double(field(offsetIdx)) ?? 0
            let (rxTone, txTone) = decodeTones(
                toneMode: field(toneIdx),
                rTone: Double(field(rToneIdx)) ?? 88.5,
                cTone: Double(field(cToneIdx)) ?? 88.5,
                txDCS: Int(field(dtcsIdx)) ?? 23,
                rxDCS: Int(field(rxDtcsIdx)) ?? (Int(field(dtcsIdx)) ?? 23),
                polarity: field(dtcsPolIdx),
                crossMode: field(crossIdx)
            )
            let bandwidth: Bandwidth = field(modeIdx).uppercased() == "NFM" ? .narrow : .wide
            let skip = field(skipIdx).uppercased() == "S"
            let powerRaw = field(powerIdx).uppercased().replacingOccurrences(of: "W", with: "")
            let power: PowerLevel = switch Double(powerRaw) {
            case let w? where w <= 1.0: .low
            case let w? where w <= 3.5: .mid
            default: .high
            }

            result.append(GMR5XChannel(
                number: number,
                name: field(nameIdx),
                rxFrequencyMHz: freq,
                duplex: duplex,
                offsetMHz: offset,
                rxTone: rxTone,
                txTone: txTone,
                power: power,
                bandwidth: bandwidth,
                scanSkip: skip,
                busyLockout: false,
                notes: field(commentIdx)
            ))
        }
        return result
    }

    // MARK: Tone conversion

    private static func encodeTones(rx: ToneSetting, tx: ToneSetting) -> (String, Double, Double, Int, Int, String, String) {
        let txPol: String = if case let .dcs(_, p) = tx { p.rawValue } else { "N" }
        let rxPol: String = if case let .dcs(_, p) = rx { p.rawValue } else { "N" }
        let pol = txPol + rxPol

        switch (tx, rx) {
        case (.none, .none):
            return ("", 88.5, 88.5, 23, 23, "NN", "Tone->Tone")
        case let (.ctcss(t), .none):
            return ("Tone", t, 88.5, 23, 23, "NN", "Tone->Tone")
        case let (.ctcss(t), .ctcss(r)) where abs(t - r) < 0.05:
            return ("TSQL", t, r, 23, 23, "NN", "Tone->Tone")
        case let (.dcs(t, _), .dcs(r, _)) where t == r && txPol == rxPol:
            return ("DTCS", 88.5, 88.5, t, r, pol, "Tone->Tone")
        default:
            let txPart: String
            let rTone: Double
            let txDCS: Int
            switch tx {
            case .none: txPart = ""; rTone = 88.5; txDCS = 23
            case let .ctcss(hz): txPart = "Tone"; rTone = hz; txDCS = 23
            case let .dcs(code, _): txPart = "DTCS"; rTone = 88.5; txDCS = code
            }
            let rxPart: String
            let cTone: Double
            let rxDCS: Int
            switch rx {
            case .none: rxPart = ""; cTone = 88.5; rxDCS = 23
            case let .ctcss(hz): rxPart = "Tone"; cTone = hz; rxDCS = 23
            case let .dcs(code, _): rxPart = "DTCS"; cTone = 88.5; rxDCS = code
            }
            return ("Cross", rTone, cTone, txDCS, rxDCS, pol, "\(txPart)->\(rxPart)")
        }
    }

    private static func decodeTones(
        toneMode: String, rTone: Double, cTone: Double,
        txDCS: Int, rxDCS: Int, polarity: String, crossMode: String
    ) -> (rx: ToneSetting, tx: ToneSetting) {
        let p = polarity.uppercased()
        let txPol: DCSPolarity = p.first == "R" || p.first == "I" ? .inverted : .normal
        let rxPol: DCSPolarity = p.dropFirst().first == "R" || p.dropFirst().first == "I" ? .inverted : .normal

        switch toneMode.lowercased() {
        case "tone":
            return (.none, .ctcss(rTone))
        case "tsql":
            return (.ctcss(cTone), .ctcss(cTone))
        case "dtcs":
            return (.dcs(rxDCS, rxPol), .dcs(txDCS, txPol))
        case "cross":
            let parts = crossMode.split(separator: "->").map { $0.lowercased() }
            let txPart = parts.first ?? ""
            let rxPart = parts.count > 1 ? parts[1] : ""
            let tx: ToneSetting = switch txPart {
            case "tone": .ctcss(rTone)
            case "dtcs": .dcs(txDCS, txPol)
            default: .none
            }
            let rx: ToneSetting = switch rxPart {
            case "tone": .ctcss(cTone)
            case "dtcs": .dcs(rxDCS, rxPol)
            default: .none
            }
            return (rx, tx)
        default:
            return (.none, .none)
        }
    }

    // MARK: RFC 4180 CSV parser

    static func parseRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if inQuotes {
                if c == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        field.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(c)
                }
            } else {
                switch c {
                case "\"":
                    inQuotes = true
                case ",":
                    row.append(field)
                    field = ""
                case "\r":
                    if i + 1 < chars.count && chars[i + 1] == "\n" { i += 1 }
                    row.append(field)
                    field = ""
                    if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
                    row = []
                case "\n":
                    row.append(field)
                    field = ""
                    if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
                    row = []
                default:
                    field.append(c)
                }
            }
            i += 1
        }
        if !field.isEmpty || !row.isEmpty {
            row.append(field)
            if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
        }
        return rows
    }

    private static func escape(_ text: String) -> String {
        if text.contains(",") || text.contains("\"") || text.contains("\n") || text.contains("\r") {
            return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return text
    }
}
