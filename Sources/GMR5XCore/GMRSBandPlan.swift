import Foundation

/// FCC Part 95E GMRS allocations, NOAA Weather channels, standard CTCSS/DCS tables,
/// and compliance checks for the Rugged Radios GMR5-X (FCC ID `2AWYH-GMR5X`).
public enum GMRSBandPlan {
    /// Listen-only VHF receive range per Rugged Radios specs (MHz).
    public static let vhfReceiveRange: ClosedRange<Double> = 134.0...176.0
    /// Listen-only UHF receive range per Rugged Radios specs (MHz).
    public static let uhfReceiveRange: ClosedRange<Double> = 400.0...480.0
    /// Standard GMRS repeater input offset (+5 MHz).
    public static let repeaterOffsetMHz: Double = 5.0

    public struct FixedChannel: Sendable, Equatable {
        public let label: String
        public let name: String
        public let frequencyMHz: Double
        public let maxPower: PowerLevel
        public let allowedBandwidth: Bandwidth
        public let duplex: Duplex
        public let isReceiveOnly: Bool
        public let bank: ChannelBank
    }

    /// Standard 22 GMRS simplex channels (Part 95E).
    public static let gmrsSimplex: [FixedChannel] = [
        .init(label: "CH 1", name: "GMRS 1", frequencyMHz: 462.5625, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 2", name: "GMRS 2", frequencyMHz: 462.5875, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 3", name: "GMRS 3", frequencyMHz: 462.6125, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 4", name: "GMRS 4", frequencyMHz: 462.6375, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 5", name: "GMRS 5", frequencyMHz: 462.6625, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 6", name: "GMRS 6", frequencyMHz: 462.6875, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 7", name: "GMRS 7", frequencyMHz: 462.7125, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        // Channels 8–14: 467 MHz interstitial, 0.5 W max, narrowband (12.5 kHz) only.
        .init(label: "CH 8", name: "GMRS 8", frequencyMHz: 467.5625, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 9", name: "GMRS 9", frequencyMHz: 467.5875, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 10", name: "GMRS 10", frequencyMHz: 467.6125, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 11", name: "GMRS 11", frequencyMHz: 467.6375, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 12", name: "GMRS 12", frequencyMHz: 467.6625, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 13", name: "GMRS 13", frequencyMHz: 467.6875, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 14", name: "GMRS 14", frequencyMHz: 467.7125, maxPower: .low, allowedBandwidth: .narrow, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 15", name: "GMRS 15", frequencyMHz: 462.5500, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 16", name: "GMRS 16", frequencyMHz: 462.5750, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 17", name: "GMRS 17", frequencyMHz: 462.6000, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 18", name: "GMRS 18", frequencyMHz: 462.6250, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 19", name: "GMRS 19", frequencyMHz: 462.6500, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 20", name: "GMRS 20", frequencyMHz: 462.6750, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 21", name: "GMRS 21", frequencyMHz: 462.7000, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
        .init(label: "CH 22", name: "GMRS 22", frequencyMHz: 462.7250, maxPower: .high, allowedBandwidth: .wide, duplex: .none, isReceiveOnly: false, bank: .gmrs),
    ]

    /// Standard 8 GMRS repeater channels (RX 462.5500–462.7250, TX +5 MHz 467.5500–467.7250).
    public static let gmrsRepeaters: [FixedChannel] = [
        .init(label: "RP 15", name: "GMRS RP15", frequencyMHz: 462.5500, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 16", name: "GMRS RP16", frequencyMHz: 462.5750, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 17", name: "GMRS RP17", frequencyMHz: 462.6000, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 18", name: "GMRS RP18", frequencyMHz: 462.6250, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 19", name: "GMRS RP19", frequencyMHz: 462.6500, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 20", name: "GMRS RP20", frequencyMHz: 462.6750, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 21", name: "GMRS RP21", frequencyMHz: 462.7000, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
        .init(label: "RP 22", name: "GMRS RP22", frequencyMHz: 462.7250, maxPower: .high, allowedBandwidth: .wide, duplex: .plus, isReceiveOnly: false, bank: .repeater),
    ]

    /// Standard 10 NOAA Weather Radio frequencies (receive only).
    public static let noaaWeather: [FixedChannel] = [
        .init(label: "WX 1", name: "NOAA WX1", frequencyMHz: 162.5500, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 2", name: "NOAA WX2", frequencyMHz: 162.4000, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 3", name: "NOAA WX3", frequencyMHz: 162.4750, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 4", name: "NOAA WX4", frequencyMHz: 162.4250, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 5", name: "NOAA WX5", frequencyMHz: 162.4500, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 6", name: "NOAA WX6", frequencyMHz: 162.5000, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 7", name: "NOAA WX7", frequencyMHz: 162.5250, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 8", name: "NOAA WX8", frequencyMHz: 161.6500, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 9", name: "NOAA WX9", frequencyMHz: 161.7750, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
        .init(label: "WX 10", name: "NOAA WX10", frequencyMHz: 163.2750, maxPower: .low, allowedBandwidth: .wide, duplex: .off, isReceiveOnly: true, bank: .weather),
    ]

    /// Standard 50 CTCSS (PL) sub-audible tones (Hz).
    public static let ctcssTones: [Double] = [
        67.0, 69.3, 71.9, 74.4, 77.0, 79.7, 82.5, 85.4, 88.5, 91.5,
        94.8, 97.4, 100.0, 103.5, 107.2, 110.9, 114.8, 118.8, 123.0, 127.3,
        131.8, 136.5, 141.3, 146.2, 151.4, 156.7, 159.8, 162.2, 165.5, 167.9,
        171.3, 173.8, 177.3, 179.9, 183.5, 186.2, 189.9, 192.8, 196.6, 199.5,
        203.5, 206.5, 210.7, 218.1, 225.7, 229.1, 233.6, 241.8, 250.3, 254.1,
    ]

    /// Standard 104 DCS (DPL) codes.
    public static let dcsCodes: [Int] = [
        23, 25, 26, 31, 32, 36, 43, 47, 51, 53, 54, 65, 71, 72, 73, 74,
        114, 115, 116, 122, 125, 131, 132, 134, 143, 145, 152, 155, 156, 162, 165, 172, 174,
        205, 212, 223, 225, 226, 243, 244, 245, 246, 251, 252, 255, 261, 263, 265, 266, 271, 274,
        306, 311, 315, 325, 331, 332, 343, 346, 351, 356, 364, 365, 371,
        411, 412, 413, 423, 431, 432, 445, 446, 452, 454, 455, 462, 464, 465, 466,
        503, 506, 516, 523, 526, 532, 546, 565,
        606, 612, 624, 627, 631, 632, 654, 662, 664,
        703, 712, 723, 731, 732, 734, 743, 754,
    ]

    public static func isReceivable(_ frequencyMHz: Double) -> Bool {
        vhfReceiveRange.contains(frequencyMHz) || uhfReceiveRange.contains(frequencyMHz)
    }

    public static func isGMRSSimplex(_ frequencyMHz: Double) -> FixedChannel? {
        gmrsSimplex.first { abs($0.frequencyMHz - frequencyMHz) < 0.0001 }
    }

    public static func isGMRSRepeaterOutput(_ frequencyMHz: Double) -> FixedChannel? {
        gmrsRepeaters.first { abs($0.frequencyMHz - frequencyMHz) < 0.0001 }
    }

    public static func isNOAAWeather(_ frequencyMHz: Double) -> Bool {
        noaaWeather.contains { abs($0.frequencyMHz - frequencyMHz) < 0.0001 }
    }

    public static func isFRSInterstitial(_ frequencyMHz: Double) -> Bool {
        guard let ch = isGMRSSimplex(frequencyMHz) else { return false }
        return ch.maxPower == .low && ch.allowedBandwidth == .narrow
    }

    public static func formatFrequency(_ frequencyMHz: Double) -> String {
        String(format: "%.4f", frequencyMHz)
    }

    public static func formatDCS(_ code: Int, polarity: DCSPolarity) -> String {
        String(format: "D%03d%@", code, polarity.rawValue)
    }

    public struct ValidationIssue: Sendable, Equatable, Identifiable {
        public enum Severity: String, Sendable {
            case error
            case warning
        }
        public let id = UUID()
        public let channelNumber: Int
        public let severity: Severity
        public let message: String

        public init(channelNumber: Int, severity: Severity, message: String) {
            self.channelNumber = channelNumber
            self.severity = severity
            self.message = message
        }
    }

    /// Validates a single channel against GMR5-X receive bands and FCC Part 95E GMRS rules.
    public static func validate(_ channel: GMR5XChannel) -> [ValidationIssue] {
        guard !channel.isEmpty else { return [] }
        var issues: [ValidationIssue] = []

        guard isReceivable(channel.rxFrequencyMHz) else {
            issues.append(.init(
                channelNumber: channel.number,
                severity: .error,
                message: "RX frequency \(formatFrequency(channel.rxFrequencyMHz)) MHz is outside GMR5-X range (134–176 or 400–480 MHz)."
            ))
            return issues
        }

        if let tx = channel.effectiveTXFrequencyMHz {
            if let simplex = isGMRSSimplex(channel.rxFrequencyMHz), abs(tx - channel.rxFrequencyMHz) < 0.0001 {
                if simplex.maxPower == .low && channel.power != .low {
                    issues.append(.init(
                        channelNumber: channel.number,
                        severity: .error,
                        message: "\(simplex.label) (467 MHz interstitial) is limited to 0.5 W (Low) under FCC Part 95E."
                    ))
                }
                if simplex.allowedBandwidth == .narrow && channel.bandwidth != .narrow {
                    issues.append(.init(
                        channelNumber: channel.number,
                        severity: .error,
                        message: "\(simplex.label) (467 MHz interstitial) must use Narrow (12.5 kHz) bandwidth."
                    ))
                }
            } else if let rep = isGMRSRepeaterOutput(channel.rxFrequencyMHz),
                      abs(tx - (rep.frequencyMHz + repeaterOffsetMHz)) < 0.0001 {
                // Valid GMRS repeater pair.
            } else {
                issues.append(.init(
                    channelNumber: channel.number,
                    severity: .error,
                    message: "TX \(formatFrequency(tx)) MHz is not a legal GMRS channel or +5 MHz repeater pair. Set Duplex to Off (listen-only)."
                ))
            }
        }

        if case let .ctcss(hz) = channel.rxTone, !ctcssTones.contains(where: { abs($0 - hz) < 0.05 }) {
            issues.append(.init(channelNumber: channel.number, severity: .warning, message: "Non-standard RX CTCSS tone \(String(format: "%.1f", hz)) Hz."))
        }
        if case let .ctcss(hz) = channel.txTone, !ctcssTones.contains(where: { abs($0 - hz) < 0.05 }) {
            issues.append(.init(channelNumber: channel.number, severity: .warning, message: "Non-standard TX CTCSS tone \(String(format: "%.1f", hz)) Hz."))
        }
        if case let .dcs(code, _) = channel.rxTone, !dcsCodes.contains(code) {
            issues.append(.init(channelNumber: channel.number, severity: .warning, message: "Non-standard RX DCS code \(code)."))
        }
        if case let .dcs(code, _) = channel.txTone, !dcsCodes.contains(code) {
            issues.append(.init(channelNumber: channel.number, severity: .warning, message: "Non-standard TX DCS code \(code)."))
        }

        if channel.name.count > GMR5XChannel.maxNameLength {
            issues.append(.init(
                channelNumber: channel.number,
                severity: .warning,
                message: "Channel name exceeds \(GMR5XChannel.maxNameLength) characters and may be truncated by the radio."
            ))
        }

        return issues
    }
}
