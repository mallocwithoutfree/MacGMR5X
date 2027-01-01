import Foundation

public enum ChannelBank: String, Codable, CaseIterable, Sendable, Identifiable {
    case all = "All Channels"
    case gmrs = "GMRS 1–22"
    case repeater = "Repeaters"
    case listenOnly = "Listen Only"
    case weather = "NOAA Weather"

    public var id: String { rawValue }
}

public enum PowerLevel: String, Codable, CaseIterable, Sendable, Identifiable {
    case high = "High"
    case mid = "Mid"
    case low = "Low"

    public var id: String { rawValue }

    public var wattsLabel: String {
        switch self {
        case .high: "5 W"
        case .mid: "2.5 W"
        case .low: "0.5 W"
        }
    }
}

public enum Bandwidth: String, Codable, CaseIterable, Sendable, Identifiable {
    case wide = "Wide"
    case narrow = "Narrow"

    public var id: String { rawValue }

    public var khzLabel: String {
        switch self {
        case .wide: "25 kHz"
        case .narrow: "12.5 kHz"
        }
    }
}

public enum Duplex: String, Codable, CaseIterable, Sendable, Identifiable {
    case none = "Simplex"
    case plus = "+"
    case minus = "-"
    case split = "Split"
    case off = "RX Only"

    public var id: String { rawValue }
}

public enum DCSPolarity: String, Codable, CaseIterable, Sendable {
    case normal = "N"
    case inverted = "I"
}

public enum ToneSetting: Codable, Equatable, Hashable, Sendable {
    case none
    case ctcss(Double)
    case dcs(Int, DCSPolarity)

    public var displayText: String {
        switch self {
        case .none: "None"
        case let .ctcss(hz): String(format: "%.1f Hz", hz)
        case let .dcs(code, polarity): GMRSBandPlan.formatDCS(code, polarity: polarity)
        }
    }

    public var shortText: String {
        switch self {
        case .none: "—"
        case let .ctcss(hz): String(format: "%.1f", hz)
        case let .dcs(code, polarity): GMRSBandPlan.formatDCS(code, polarity: polarity)
        }
    }
}

public struct GMR5XChannel: Codable, Equatable, Identifiable, Sendable {
    public static let maxChannels = 200
    public static let maxNameLength = 16

    public var number: Int
    public var name: String
    public var rxFrequencyMHz: Double
    public var duplex: Duplex
    public var offsetMHz: Double
    public var rxTone: ToneSetting
    public var txTone: ToneSetting
    public var power: PowerLevel
    public var bandwidth: Bandwidth
    public var scanSkip: Bool
    public var busyLockout: Bool
    public var notes: String

    public var id: Int { number }

    public var isEmpty: Bool {
        rxFrequencyMHz <= 0
    }

    public var isReceiveOnly: Bool {
        duplex == .off
    }

    public var effectiveTXFrequencyMHz: Double? {
        guard !isEmpty else { return nil }
        switch duplex {
        case .off: return nil
        case .none: return rxFrequencyMHz
        case .plus: return rxFrequencyMHz + offsetMHz
        case .minus: return rxFrequencyMHz - offsetMHz
        case .split: return offsetMHz
        }
    }

    public var bank: ChannelBank {
        guard !isEmpty else { return .all }
        if GMRSBandPlan.isNOAAWeather(rxFrequencyMHz) { return .weather }
        if duplex == .off { return .listenOnly }
        if duplex == .plus && GMRSBandPlan.isGMRSRepeaterOutput(rxFrequencyMHz) != nil { return .repeater }
        if GMRSBandPlan.isGMRSSimplex(rxFrequencyMHz) != nil { return .gmrs }
        return .listenOnly
    }

    public var validationIssues: [GMRSBandPlan.ValidationIssue] {
        GMRSBandPlan.validate(self)
    }

    public static func empty(number: Int) -> GMR5XChannel {
        GMR5XChannel(
            number: number,
            name: "",
            rxFrequencyMHz: 0,
            duplex: .none,
            offsetMHz: 0,
            rxTone: .none,
            txTone: .none,
            power: .high,
            bandwidth: .wide,
            scanSkip: false,
            busyLockout: false,
            notes: ""
        )
    }

    public init(
        number: Int,
        name: String,
        rxFrequencyMHz: Double,
        duplex: Duplex = .none,
        offsetMHz: Double = 0,
        rxTone: ToneSetting = .none,
        txTone: ToneSetting = .none,
        power: PowerLevel = .high,
        bandwidth: Bandwidth = .wide,
        scanSkip: Bool = false,
        busyLockout: Bool = false,
        notes: String = ""
    ) {
        self.number = number
        self.name = name
        self.rxFrequencyMHz = rxFrequencyMHz
        self.duplex = duplex
        self.offsetMHz = offsetMHz
        self.rxTone = rxTone
        self.txTone = txTone
        self.power = power
        self.bandwidth = bandwidth
        self.scanSkip = scanSkip
        self.busyLockout = busyLockout
        self.notes = notes
    }
}

public enum SideKeyAction: String, Codable, CaseIterable, Sendable, Identifiable {
    case none = "None"
    case monitor = "Monitor"
    case scan = "Scan"
    case weather = "Weather Alert"
    case fmRadio = "FM Radio"
    case flashlight = "Flashlight"
    case powerToggle = "High / Low Power"
    case bluetoothToggle = "Bluetooth"
    case sosAlarm = "Alarm"

    public var id: String { rawValue }
}

public enum ScanResumeMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case time = "Time (TO)"
    case carrier = "Carrier (CO)"
    case search = "Search (SE)"

    public var id: String { rawValue }
}

public enum DisplayMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case frequency = "Frequency"
    case channelNumber = "Channel #"
    case name = "Name"

    public var id: String { rawValue }
}

public enum LEDDisplayMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case off = "Off"
    case on = "On"
    case auto = "Auto"

    public var id: String { rawValue }
}

public enum IntroScreenMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case off = "Off"
    case voltage = "Voltage"
    case message = "Boot Message"

    public var id: String { rawValue }
}

public enum KeyLockMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case all = "All"
    case ptt = "PTT"
    case key = "Keypad"
    case keyAndSideKey = "Key & Side Key"

    public var id: String { rawValue }
}

public enum PriorityTransmitMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case lastChannel = "Last CH"
    case mainChannel = "Main CH"

    public var id: String { rawValue }
}

public struct GMR5XSettings: Codable, Equatable, Sendable {
    // Live-mapped to TH-UV88 / GMR5-X EEPROM (0x1140–0x1142, 0x116C–0x1176, 0x1940–0x195F)
    public var squelchLevel: Int = 3              // 0 (Off), 1–9
    public var voxEnabled: Bool = false
    public var voxLevel: Int = 5                  // 1–7 on TH-UV88
    public var voxDelaySeconds: Double = 2.0      // 0.5–5.0 s (step 0.5)
    public var timeOutTimerSeconds: Int = 60      // 0 (Off), 30–270 s (step 30)
    public var dualWatch: Bool = false
    public var rogerBeep: Bool = false
    public var keyBeep: Bool = false
    public var voicePrompts: Bool = false
    public var radioMonitor: Bool = true
    public var autoKeyLock: Bool = false
    public var keyLockMode: KeyLockMode = .keyAndSideKey
    public var batterySaveRatio: Int = 0          // 0=Off, 1=1:1, 2=1:2, 3=1:4
    public var scanResume: ScanResumeMode = .time
    public var displayMode: DisplayMode = .name
    public var ledMode: LEDDisplayMode = .auto
    public var introScreenMode: IntroScreenMode = .voltage
    public var priorityTransmit: PriorityTransmitMode = .lastChannel
    public var defaultChannelA: Int = 22          // 1–200 (1-based)
    public var defaultChannelB: Int = 43          // 1–200 (1-based)
    public var channelModeA: Bool = true          // true=Channel/MR, false=VFO/Freq
    public var channelModeB: Bool = true
    public var bootMessage: String = "UV-88"      // openradioname.name1 (max 15 chars)
    public var bootMessageLine2: String = "VHF_UHF" // openradioname.name2 (max 15 chars)
    public var tailElimination: Bool = false

    // Offline / .gmr5x metadata (not mapped in TH-UV88 B1.93 EEPROM)
    public var backlightSeconds: Int = 10         // 0 (always on) or 5–30
    public var weatherAlert: Bool = true
    public var bluetoothEnabled: Bool = true
    public var autoLockSeconds: Int = 0           // 0 (off) or 5–60
    public var p1Short: SideKeyAction = .monitor
    public var p1Long: SideKeyAction = .flashlight
    public var p2Short: SideKeyAction = .weather
    public var p2Long: SideKeyAction = .powerToggle

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = GMR5XSettings()
        squelchLevel = try c.decodeIfPresent(Int.self, forKey: .squelchLevel) ?? d.squelchLevel
        voxEnabled = try c.decodeIfPresent(Bool.self, forKey: .voxEnabled) ?? d.voxEnabled
        voxLevel = try c.decodeIfPresent(Int.self, forKey: .voxLevel) ?? d.voxLevel
        voxDelaySeconds = try c.decodeIfPresent(Double.self, forKey: .voxDelaySeconds) ?? d.voxDelaySeconds
        timeOutTimerSeconds = try c.decodeIfPresent(Int.self, forKey: .timeOutTimerSeconds) ?? d.timeOutTimerSeconds
        dualWatch = try c.decodeIfPresent(Bool.self, forKey: .dualWatch) ?? d.dualWatch
        rogerBeep = try c.decodeIfPresent(Bool.self, forKey: .rogerBeep) ?? d.rogerBeep
        keyBeep = try c.decodeIfPresent(Bool.self, forKey: .keyBeep) ?? d.keyBeep
        voicePrompts = try c.decodeIfPresent(Bool.self, forKey: .voicePrompts) ?? d.voicePrompts
        radioMonitor = try c.decodeIfPresent(Bool.self, forKey: .radioMonitor) ?? d.radioMonitor
        autoKeyLock = try c.decodeIfPresent(Bool.self, forKey: .autoKeyLock) ?? d.autoKeyLock
        keyLockMode = try c.decodeIfPresent(KeyLockMode.self, forKey: .keyLockMode) ?? d.keyLockMode
        batterySaveRatio = try c.decodeIfPresent(Int.self, forKey: .batterySaveRatio) ?? d.batterySaveRatio
        scanResume = try c.decodeIfPresent(ScanResumeMode.self, forKey: .scanResume) ?? d.scanResume
        displayMode = try c.decodeIfPresent(DisplayMode.self, forKey: .displayMode) ?? d.displayMode
        ledMode = try c.decodeIfPresent(LEDDisplayMode.self, forKey: .ledMode) ?? d.ledMode
        introScreenMode = try c.decodeIfPresent(IntroScreenMode.self, forKey: .introScreenMode) ?? d.introScreenMode
        priorityTransmit = try c.decodeIfPresent(PriorityTransmitMode.self, forKey: .priorityTransmit) ?? d.priorityTransmit
        defaultChannelA = try c.decodeIfPresent(Int.self, forKey: .defaultChannelA) ?? d.defaultChannelA
        defaultChannelB = try c.decodeIfPresent(Int.self, forKey: .defaultChannelB) ?? d.defaultChannelB
        channelModeA = try c.decodeIfPresent(Bool.self, forKey: .channelModeA) ?? d.channelModeA
        channelModeB = try c.decodeIfPresent(Bool.self, forKey: .channelModeB) ?? d.channelModeB
        bootMessage = try c.decodeIfPresent(String.self, forKey: .bootMessage) ?? d.bootMessage
        bootMessageLine2 = try c.decodeIfPresent(String.self, forKey: .bootMessageLine2) ?? d.bootMessageLine2
        tailElimination = try c.decodeIfPresent(Bool.self, forKey: .tailElimination) ?? d.tailElimination
        backlightSeconds = try c.decodeIfPresent(Int.self, forKey: .backlightSeconds) ?? d.backlightSeconds
        weatherAlert = try c.decodeIfPresent(Bool.self, forKey: .weatherAlert) ?? d.weatherAlert
        bluetoothEnabled = try c.decodeIfPresent(Bool.self, forKey: .bluetoothEnabled) ?? d.bluetoothEnabled
        autoLockSeconds = try c.decodeIfPresent(Int.self, forKey: .autoLockSeconds) ?? d.autoLockSeconds
        p1Short = try c.decodeIfPresent(SideKeyAction.self, forKey: .p1Short) ?? d.p1Short
        p1Long = try c.decodeIfPresent(SideKeyAction.self, forKey: .p1Long) ?? d.p1Long
        p2Short = try c.decodeIfPresent(SideKeyAction.self, forKey: .p2Short) ?? d.p2Short
        p2Long = try c.decodeIfPresent(SideKeyAction.self, forKey: .p2Long) ?? d.p2Long
    }
}

public struct GMR5XCodeplug: Codable, Equatable, Sendable {
    public static let schemaVersion = 1
    public static let radioModel = "Rugged Radios GMR5-X"
    public static let fccID = "2AWYH-GMR5X"

    public var schemaVersion: Int = Self.schemaVersion
    public var model: String = Self.radioModel
    public var fccID: String = Self.fccID
    public var notes: String = ""
    public var modifiedAt: Date = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
    public var settings: GMR5XSettings = GMR5XSettings()
    public var channels: [GMR5XChannel]

    /// True once read from real hardware via a verified protocol driver.
    public var sourceDescription: String = "Factory Preset"

    public init(channels: [GMR5XChannel], settings: GMR5XSettings = GMR5XSettings(), notes: String = "", sourceDescription: String = "Factory Preset") {
        var padded = Array(repeating: GMR5XChannel.empty(number: 1), count: GMR5XChannel.maxChannels)
        for i in 0..<GMR5XChannel.maxChannels {
            padded[i] = .empty(number: i + 1)
        }
        for ch in channels where (1...GMR5XChannel.maxChannels).contains(ch.number) {
            padded[ch.number - 1] = ch
        }
        self.channels = padded
        self.settings = settings
        self.notes = notes
        self.sourceDescription = sourceDescription
    }

    public var populatedChannels: [GMR5XChannel] {
        channels.filter { !$0.isEmpty }
    }

    public var validationIssues: [GMRSBandPlan.ValidationIssue] {
        channels.flatMap(\.validationIssues)
    }

    public var hasErrors: Bool {
        validationIssues.contains { $0.severity == .error }
    }

    /// Standard pre-programmed layout matching the GMR5-X specs:
    /// Ch 1–22 GMRS simplex, Ch 23–30 GMRS repeaters (RP15–RP22), Ch 31–40 NOAA WX1–WX10.
    public static func factoryPreset() -> GMR5XCodeplug {
        var list: [GMR5XChannel] = []
        var n = 1
        for spec in GMRSBandPlan.gmrsSimplex {
            list.append(GMR5XChannel(
                number: n,
                name: spec.name,
                rxFrequencyMHz: spec.frequencyMHz,
                duplex: spec.duplex,
                offsetMHz: 0,
                rxTone: .none,
                txTone: .none,
                power: spec.maxPower,
                bandwidth: spec.allowedBandwidth,
                scanSkip: false,
                busyLockout: false,
                notes: spec.maxPower == .low ? "FRS/GMRS interstitial (0.5 W narrowband)" : "GMRS simplex"
            ))
            n += 1
        }
        for spec in GMRSBandPlan.gmrsRepeaters {
            list.append(GMR5XChannel(
                number: n,
                name: spec.name,
                rxFrequencyMHz: spec.frequencyMHz,
                duplex: .plus,
                offsetMHz: GMRSBandPlan.repeaterOffsetMHz,
                rxTone: .none,
                txTone: .none,
                power: .high,
                bandwidth: .wide,
                scanSkip: false,
                busyLockout: false,
                notes: "GMRS repeater (+5 MHz); add local CTCSS/DCS tone"
            ))
            n += 1
        }
        for spec in GMRSBandPlan.noaaWeather {
            list.append(GMR5XChannel(
                number: n,
                name: spec.name,
                rxFrequencyMHz: spec.frequencyMHz,
                duplex: .off,
                offsetMHz: 0,
                rxTone: .none,
                txTone: .none,
                power: .low,
                bandwidth: .wide,
                scanSkip: true,
                busyLockout: false,
                notes: "NOAA Weather Radio (listen only)"
            ))
            n += 1
        }
        return GMR5XCodeplug(
            channels: list,
            settings: GMR5XSettings(),
            notes: "Standard Part 95E GMRS + repeaters + NOAA weather preset.",
            sourceDescription: "Factory Preset (40 programmed / 200 slots)"
        )
    }

    public func encodeJSON() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    public static func decodeJSON(_ data: Data) throws -> GMR5XCodeplug {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(GMR5XCodeplug.self, from: data)
    }
}

/// Computes human-readable diffs between a baseline codeplug (read from radio / last saved)
/// and an edited codeplug so every write sheet shows exactly what will change.
public struct CodeplugDiff: Sendable, Equatable {
    public struct ChannelChange: Sendable, Equatable, Identifiable {
        public enum Kind: String, Sendable {
            case added = "Add"
            case modified = "Edit"
            case cleared = "Clear"
        }
        public let number: Int
        public let kind: Kind
        public let summary: String
        public var id: Int { number }
    }

    public let channelChanges: [ChannelChange]
    public let settingChanges: [String]

    public var isEmpty: Bool {
        channelChanges.isEmpty && settingChanges.isEmpty
    }

    public static func between(_ old: GMR5XCodeplug, _ new: GMR5XCodeplug) -> CodeplugDiff {
        var chChanges: [ChannelChange] = []
        for idx in 0..<GMR5XChannel.maxChannels {
            let a = old.channels[idx]
            let b = new.channels[idx]
            guard a != b else { continue }
            if a.isEmpty && !b.isEmpty {
                chChanges.append(.init(
                    number: b.number,
                    kind: .added,
                    summary: "CH \(b.number): \(b.name.isEmpty ? "(unnamed)" : b.name) · \(GMRSBandPlan.formatFrequency(b.rxFrequencyMHz)) MHz"
                ))
            } else if !a.isEmpty && b.isEmpty {
                chChanges.append(.init(
                    number: a.number,
                    kind: .cleared,
                    summary: "CH \(a.number): cleared (was \(a.name) · \(GMRSBandPlan.formatFrequency(a.rxFrequencyMHz)))"
                ))
            } else {
                var fields: [String] = []
                if a.name != b.name { fields.append("name \"\(a.name)\" → \"\(b.name)\"") }
                if abs(a.rxFrequencyMHz - b.rxFrequencyMHz) > 0.00001 {
                    fields.append("freq \(GMRSBandPlan.formatFrequency(a.rxFrequencyMHz)) → \(GMRSBandPlan.formatFrequency(b.rxFrequencyMHz))")
                }
                if a.duplex != b.duplex || abs(a.offsetMHz - b.offsetMHz) > 0.00001 {
                    fields.append("duplex \(a.duplex.rawValue) → \(b.duplex.rawValue)")
                }
                if a.rxTone != b.rxTone { fields.append("RX tone \(a.rxTone.displayText) → \(b.rxTone.displayText)") }
                if a.txTone != b.txTone { fields.append("TX tone \(a.txTone.displayText) → \(b.txTone.displayText)") }
                if a.power != b.power { fields.append("power \(a.power.rawValue) → \(b.power.rawValue)") }
                if a.bandwidth != b.bandwidth { fields.append("BW \(a.bandwidth.rawValue) → \(b.bandwidth.rawValue)") }
                if a.scanSkip != b.scanSkip { fields.append("skip \(a.scanSkip ? "on" : "off") → \(b.scanSkip ? "on" : "off")") }
                if a.busyLockout != b.busyLockout { fields.append("BCL \(a.busyLockout ? "on" : "off") → \(b.busyLockout ? "on" : "off")") }
                if a.notes != b.notes { fields.append("notes updated") }
                chChanges.append(.init(
                    number: b.number,
                    kind: .modified,
                    summary: "CH \(b.number): " + fields.joined(separator: ", ")
                ))
            }
        }

        var sChanges: [String] = []
        let o = old.settings, n = new.settings
        func cmp<T: Equatable>(_ label: String, _ a: T, _ b: T) {
            if a != b { sChanges.append("\(label): \(a) → \(b)") }
        }
        cmp("Squelch", o.squelchLevel, n.squelchLevel)
        cmp("VOX", o.voxEnabled, n.voxEnabled)
        cmp("VOX level", o.voxLevel, n.voxLevel)
        cmp("VOX delay (s)", o.voxDelaySeconds, n.voxDelaySeconds)
        cmp("Timeout timer (s)", o.timeOutTimerSeconds, n.timeOutTimerSeconds)
        cmp("Dual watch", o.dualWatch, n.dualWatch)
        cmp("Roger beep", o.rogerBeep, n.rogerBeep)
        cmp("Key beep", o.keyBeep, n.keyBeep)
        cmp("Voice prompts", o.voicePrompts, n.voicePrompts)
        cmp("Radio monitor", o.radioMonitor, n.radioMonitor)
        cmp("Auto key lock", o.autoKeyLock, n.autoKeyLock)
        cmp("Key lock mode", o.keyLockMode.rawValue, n.keyLockMode.rawValue)
        cmp("Backlight (s)", o.backlightSeconds, n.backlightSeconds)
        cmp("Battery save", o.batterySaveRatio, n.batterySaveRatio)
        cmp("Scan resume", o.scanResume.rawValue, n.scanResume.rawValue)
        cmp("Display mode", o.displayMode.rawValue, n.displayMode.rawValue)
        cmp("LED mode", o.ledMode.rawValue, n.ledMode.rawValue)
        cmp("Intro screen", o.introScreenMode.rawValue, n.introScreenMode.rawValue)
        cmp("Priority TX", o.priorityTransmit.rawValue, n.priorityTransmit.rawValue)
        cmp("Weather alert", o.weatherAlert, n.weatherAlert)
        cmp("Bluetooth", o.bluetoothEnabled, n.bluetoothEnabled)
        cmp("Auto lock (s)", o.autoLockSeconds, n.autoLockSeconds)
        cmp("Default CH A", o.defaultChannelA, n.defaultChannelA)
        cmp("Default CH B", o.defaultChannelB, n.defaultChannelB)
        cmp("CH mode A", o.channelModeA, n.channelModeA)
        cmp("CH mode B", o.channelModeB, n.channelModeB)
        cmp("P1 short", o.p1Short.rawValue, n.p1Short.rawValue)
        cmp("P1 long", o.p1Long.rawValue, n.p1Long.rawValue)
        cmp("P2 short", o.p2Short.rawValue, n.p2Short.rawValue)
        cmp("P2 long", o.p2Long.rawValue, n.p2Long.rawValue)
        cmp("Boot message", o.bootMessage, n.bootMessage)
        cmp("Boot message line 2", o.bootMessageLine2, n.bootMessageLine2)
        cmp("Tail elimination", o.tailElimination, n.tailElimination)

        return CodeplugDiff(channelChanges: chChanges, settingChanges: sChanges)
    }
}
