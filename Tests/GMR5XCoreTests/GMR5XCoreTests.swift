import Foundation
import Testing
@testable import GMR5XCore

@Suite("GMR5-X band plan and Part 95E validation")
struct GMRSBandPlanTests {
    @Test("Factory preset has 22 GMRS, 8 repeaters, 10 NOAA WX and zero errors")
    func factoryPresetValid() {
        let preset = GMR5XCodeplug.factoryPreset()
        #expect(preset.populatedChannels.count == 40)
        #expect(preset.channels.count == GMR5XChannel.maxChannels)
        #expect(!preset.hasErrors)
        #expect(preset.validationIssues.isEmpty)
        #expect(preset.populatedChannels.filter { $0.bank == .gmrs }.count == 22)
        #expect(preset.populatedChannels.filter { $0.bank == .repeater }.count == 8)
        #expect(preset.populatedChannels.filter { $0.bank == .weather }.count == 10)
    }

    @Test("Rejects high power and wide bandwidth on Ch 8–14 (467 MHz interstitial)")
    func rejectsIllegalInterstitial() {
        let bad = GMR5XChannel(
            number: 8,
            name: "GMRS 8",
            rxFrequencyMHz: 467.5625,
            duplex: .none,
            power: .high,
            bandwidth: .wide
        )
        let issues = GMRSBandPlan.validate(bad)
        #expect(issues.count == 2)
        #expect(issues.allSatisfy { $0.severity == .error })
    }

    @Test("Allows listen-only VHF/UHF frequencies and rejects out-of-band")
    func receiveOnlyAndOutOfBand() {
        let vhf = GMR5XChannel(number: 50, name: "2M CALL", rxFrequencyMHz: 146.5200, duplex: .off)
        #expect(GMRSBandPlan.validate(vhf).isEmpty)

        let badTX = GMR5XChannel(number: 51, name: "BAD TX", rxFrequencyMHz: 146.5200, duplex: .none)
        #expect(GMRSBandPlan.validate(badTX).contains { $0.severity == .error })

        let outOfBand = GMR5XChannel(number: 52, name: "AIR", rxFrequencyMHz: 118.0000, duplex: .off)
        #expect(GMRSBandPlan.validate(outOfBand).contains { $0.severity == .error })
    }
}

@Suite("CHIRP CSV round-trip")
struct CHIRPCsvTests {
    @Test("Exports and re-imports simplex, repeater, CTCSS, DCS, and RX-only channels")
    func roundTrip() throws {
        let originals = [
            GMR5XChannel(number: 1, name: "TRAIL 1", rxFrequencyMHz: 462.5625, duplex: .none, power: .high, bandwidth: .wide, notes: "Camp, North"),
            GMR5XChannel(number: 23, name: "LOCAL RP", rxFrequencyMHz: 462.6500, duplex: .plus, offsetMHz: 5.0, rxTone: .ctcss(141.3), txTone: .ctcss(141.3), power: .high, bandwidth: .wide),
            GMR5XChannel(number: 24, name: "DCS TEST", rxFrequencyMHz: 462.6750, duplex: .plus, offsetMHz: 5.0, rxTone: .dcs(23, .normal), txTone: .dcs(23, .normal), power: .high, bandwidth: .wide),
            GMR5XChannel(number: 25, name: "SPLIT T", rxFrequencyMHz: 462.7000, duplex: .plus, offsetMHz: 5.0, rxTone: .none, txTone: .ctcss(88.5), power: .high, bandwidth: .wide),
            GMR5XChannel(number: 31, name: "NOAA WX1", rxFrequencyMHz: 162.5500, duplex: .off, power: .low, bandwidth: .wide, scanSkip: true),
        ]
        let csv = CHIRPCsv.export(originals)
        let parsed = try CHIRPCsv.parse(csv)
        #expect(parsed.count == originals.count)
        for (a, b) in zip(originals, parsed) {
            #expect(a.number == b.number)
            #expect(a.name == b.name)
            #expect(abs(a.rxFrequencyMHz - b.rxFrequencyMHz) < 0.0001)
            #expect(a.duplex == b.duplex)
            #expect(a.rxTone == b.rxTone)
            #expect(a.txTone == b.txTone)
            #expect(a.power == b.power)
            #expect(a.bandwidth == b.bandwidth)
            #expect(a.scanSkip == b.scanSkip)
            #expect(a.notes == b.notes)
        }
    }

    @Test("Rejects CSV without Frequency column")
    func missingColumn() {
        #expect(throws: CHIRPCsv.CSVError.missingColumn("Frequency")) {
            try CHIRPCsv.parse("Location,Name\n1,Test\n")
        }
    }
}

@Suite("Codeplug persistence, diffing, and golden backups")
struct CodeplugAndBackupTests {
    @Test("JSON encode/decode round-trip and diff detection")
    func codeplugAndDiff() throws {
        let base = GMR5XCodeplug.factoryPreset()
        var edited = base
        edited.channels[0].name = "BASECAMP"
        edited.channels[40] = GMR5XChannel(number: 41, name: "MURS 1", rxFrequencyMHz: 151.8200, duplex: .off)
        edited.settings.rogerBeep = true

        let decoded = try GMR5XCodeplug.decodeJSON(edited.encodeJSON())
        #expect(decoded == edited)

        let diff = CodeplugDiff.between(base, edited)
        #expect(diff.channelChanges.count == 2)
        #expect(diff.channelChanges.first?.kind == .modified)
        #expect(diff.channelChanges.last?.kind == .added)
        #expect(diff.settingChanges == ["Roger beep: false → true"])
    }

    @Test("Golden backup verifies SHA-256 and detects tampering")
    func goldenBackupIntegrity() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacGMR5X-backup-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = GoldenBackupStore(directory: dir)
        let saved = try store.saveCodeplug(.factoryPreset(), label: "Test golden")
        let loaded = try store.loadCodeplug(for: saved)
        #expect(loaded.populatedChannels.count == 40)
        #expect(store.list().count == 1)

        // Tamper with the file and verify integrity check fails.
        let url = store.fileURL(for: saved)
        var bytes = try Data(contentsOf: url)
        bytes[0] ^= 0xFF
        try bytes.write(to: url)
        #expect(throws: GoldenBackupStore.BackupError.self) {
            try store.loadCodeplug(for: saved)
        }
    }

    @Test("Simulated radio protocol reads and writes cleanly")
    func simulatorRoundTrip() async throws {
        let sim = SimulatedRadioProtocol()
        var (cp, raw) = try await sim.readCodeplug()
        #expect(raw != nil)
        cp.channels[0].name = "NEWNAME"
        try await sim.writeCodeplug(cp)
        let (after, _) = try await sim.readCodeplug()
        #expect(after.channels[0].name == "NEWNAME")
    }

    @Test("Probe exchange hex and ASCII formatting + JSONL export")
    func probeFormatting() throws {
        let ex = ProbeExchange(baudRate: 9600, probeName: "Test", tx: Data([0x50, 0xBB]), rx: Data([0x06, 0x41, 0x42]))
        #expect(ex.gotReply)
        #expect(ex.txHex == "50 bb")
        #expect(ex.rxHex == "06 41 42")
        #expect(ex.rxASCII == ".AB")

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("probe-\(UUID().uuidString).jsonl")
        defer { try? FileManager.default.removeItem(at: url) }
        try ProtocolProbe.writeJSONL([ex], to: url)
        let text = try String(contentsOf: url, encoding: .utf8)
        #expect(text.contains("9600"))
        #expect(text.contains("06 41 42"))
    }
}

@Suite("TH-UV88 / GMR5-X (UV3X) protocol & memory map")
struct THUV88Tests {
    @Test("Builds valid read/write frames and checksums")
    func frameAndChecksum() {
        let read = THUV88Protocol.makeReadFrame(address: 0x0020, length: 0x20)
        #expect(read == Data([0xFE, 0xFE, 0xEE, 0xEF, 0xEB, 0x00, 0x00, 0x00, 0x20, 0x00, 0x20, 0xFD]))
        #expect(THUV88Protocol.checksum(Data([0x00, 0x00, 0x00, 0x00])) == 0x00)
        #expect(THUV88Protocol.checksum(Data([0x01, 0x02])) == 0xFD)
    }

    @Test("Round-trips simplex, repeater, CTCSS, DCS, RX-only, 16-char name and preserves untouched bytes")
    func memoryMapRoundTrip() throws {
        var base = Data(repeating: 0xA5, count: THUV88Protocol.memorySize)
        // Mark an untouched byte in the protected calibration range to verify it is preserved.
        base[0x1700] = 0x42
        let cp = GMR5XCodeplug(channels: [
            GMR5XChannel(number: 1, name: "GMRS 1 BASECAMP", rxFrequencyMHz: 462.5625, duplex: .none, power: .high, bandwidth: .narrow),
            GMR5XChannel(number: 2, name: "R PISMO", rxFrequencyMHz: 462.6250, duplex: .plus, offsetMHz: 5.0, rxTone: .ctcss(141.3), txTone: .ctcss(141.3), power: .high, bandwidth: .wide),
            GMR5XChannel(number: 3, name: "DCS TEST", rxFrequencyMHz: 467.5625, duplex: .none, rxTone: .dcs(23, .inverted), txTone: .dcs(23, .normal), power: .low, bandwidth: .narrow, scanSkip: true),
            GMR5XChannel(number: 4, name: "WEATHER1", rxFrequencyMHz: 162.5500, duplex: .off, power: .low, bandwidth: .wide, scanSkip: true),
        ])
        let encoded = try THUV88MemoryMap.encode(cp, onto: base)
        #expect(encoded[0x1700] == 0x42)
        let decoded = try THUV88MemoryMap.decode(encoded, modelID: "UV3X")
        #expect(decoded.populatedChannels.count == 4)

        let c1 = decoded.channels[0]
        #expect(c1.name == "GMRS 1 BASECAMP")
        #expect(abs(c1.rxFrequencyMHz - 462.5625) < 0.0001)
        #expect(c1.duplex == .none && c1.power == .high && c1.bandwidth == .narrow)

        let c2 = decoded.channels[1]
        #expect(c2.name == "R PISMO")
        #expect(c2.duplex == .plus && abs(c2.offsetMHz - 5.0) < 0.0001)
        #expect(c2.rxTone == .ctcss(141.3) && c2.txTone == .ctcss(141.3))

        let c3 = decoded.channels[2]
        #expect(c3.rxTone == .dcs(23, .inverted) && c3.txTone == .dcs(23, .normal))
        #expect(c3.power == .low && c3.bandwidth == .narrow && c3.scanSkip)

        let c4 = decoded.channels[3]
        #expect(c4.name == "WEATHER1" && c4.duplex == .off && c4.scanSkip)
    }

    @Test("Decodes real GMR5-X golden dump when present in LocalData")
    func goldenDumpDecode() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("LocalData/gmr5x-golden-2026-12-31.bin")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let raw = try Data(contentsOf: url)
        let cp = try THUV88MemoryMap.decode(raw, modelID: "UV3X")
        #expect(cp.populatedChannels.count == 83)
        #expect(cp.channels[0].name == "1")
        #expect(abs(cp.channels[0].rxFrequencyMHz - 462.5625) < 0.0001)
        #expect(cp.channels[74].name == "R PISMO")
        #expect(cp.channels[75].name == "RGLAMIS")
        #expect(cp.channels[76].name == "WEATHER1")
        #expect(cp.channels[76].duplex == .off)

        // Verify real golden settings decoded accurately
        #expect(cp.settings.squelchLevel == 3)
        #expect(cp.settings.timeOutTimerSeconds == 60)
        #expect(cp.settings.defaultChannelA == 22)
        #expect(cp.settings.defaultChannelB == 43)
        #expect(cp.settings.displayMode == .name)
        #expect(cp.settings.ledMode == .auto)
        #expect(cp.settings.introScreenMode == .voltage)
        #expect(cp.settings.keyLockMode == .keyAndSideKey)
        #expect(cp.settings.bootMessage == "UV-88")
        #expect(cp.settings.bootMessageLine2 == "VHF_UHF")

        // Unmodified round-trip must preserve EVERY byte of the golden dump
        let reencoded = try THUV88MemoryMap.encode(cp, onto: raw)
        let diffs = (0..<raw.count).filter { reencoded[$0] != raw[$0] }
        #expect(diffs.isEmpty)
    }

    @Test("Round-trips all mapped TH-UV88 settings and preserves untouched bytes")
    func settingsRoundTrip() throws {
        var base = Data(repeating: 0x00, count: THUV88Protocol.memorySize)
        base[0x1140] = 0x08   // preserve unk2
        base[0x1143] = 0x05   // untouched A/B byte
        base[0x1160] = 0x02   // untouched sidekey/GMR5X region
        base[0x116C] = 0x20   // preserve offFreqVoltage nibble
        base[0x116D] = 0x06   // preserve unk2
        base[0x1174] = 0x07   // preserve light color bits
        base[0x1176] = 0xA0   // preserve upper nibble

        var cp = GMR5XCodeplug(channels: [])
        cp.settings.squelchLevel = 7
        cp.settings.keyBeep = true
        cp.settings.introScreenMode = .message
        cp.settings.priorityTransmit = .mainChannel
        cp.settings.timeOutTimerSeconds = 180
        cp.settings.rogerBeep = true
        cp.settings.tailElimination = true
        cp.settings.displayMode = .channelNumber
        cp.settings.scanResume = .carrier
        cp.settings.ledMode = .on
        cp.settings.voicePrompts = true
        cp.settings.radioMonitor = false
        cp.settings.autoKeyLock = true
        cp.settings.dualWatch = true
        cp.settings.voxEnabled = true
        cp.settings.voxDelaySeconds = 3.5
        cp.settings.voxLevel = 6
        cp.settings.batterySaveRatio = 3
        cp.settings.keyLockMode = .ptt
        cp.settings.defaultChannelA = 22
        cp.settings.defaultChannelB = 8
        cp.settings.channelModeA = true
        cp.settings.channelModeB = false
        cp.settings.bootMessage = "BIGJIM"
        cp.settings.bootMessageLine2 = "GMRS5X"

        let encoded = try THUV88MemoryMap.encode(cp, onto: base)
        #expect(encoded[0x1140] & 0x0F == 0x08)
        #expect(encoded[0x1143] == 0x05)
        #expect(encoded[0x1160] == 0x02)
        #expect(encoded[0x116C] & 0xF0 == 0x20)
        #expect(encoded[0x116D] & 0x06 == 0x06)
        #expect(encoded[0x1174] & 0x07 == 0x07)
        #expect(encoded[0x1176] & 0xF0 == 0xA0)

        let decoded = try THUV88MemoryMap.decode(encoded, modelID: "UV3X")
        #expect(decoded.settings.squelchLevel == 7)
        #expect(decoded.settings.keyBeep == true)
        #expect(decoded.settings.introScreenMode == .message)
        #expect(decoded.settings.priorityTransmit == .mainChannel)
        #expect(decoded.settings.timeOutTimerSeconds == 180)
        #expect(decoded.settings.rogerBeep == true)
        #expect(decoded.settings.tailElimination == true)
        #expect(decoded.settings.displayMode == .channelNumber)
        #expect(decoded.settings.scanResume == .carrier)
        #expect(decoded.settings.ledMode == .on)
        #expect(decoded.settings.voicePrompts == true)
        #expect(decoded.settings.radioMonitor == false)
        #expect(decoded.settings.autoKeyLock == true)
        #expect(decoded.settings.dualWatch == true)
        #expect(decoded.settings.voxEnabled == true)
        #expect(abs(decoded.settings.voxDelaySeconds - 3.5) < 0.001)
        #expect(decoded.settings.voxLevel == 6)
        #expect(decoded.settings.batterySaveRatio == 3)
        #expect(decoded.settings.keyLockMode == .ptt)
        #expect(decoded.settings.defaultChannelA == 22)
        #expect(decoded.settings.defaultChannelB == 8)
        #expect(decoded.settings.channelModeA == true)
        #expect(decoded.settings.channelModeB == false)
        #expect(decoded.settings.bootMessage == "BIGJIM")
        #expect(decoded.settings.bootMessageLine2 == "GMRS5X")
    }

    @Test("Decodes legacy .gmr5x JSON missing newer settings keys")
    func legacySettingsJSON() throws {
        let json = """
        {"schemaVersion":1,"model":"Rugged Radios GMR5-X","fccID":"2AWYH-GMR5X","notes":"","modifiedAt":"2026-12-30T00:00:00Z","sourceDescription":"Legacy","channels":[],"settings":{"squelchLevel":4,"rogerBeep":true}}
        """
        let cp = try GMR5XCodeplug.decodeJSON(Data(json.utf8))
        #expect(cp.settings.squelchLevel == 4)
        #expect(cp.settings.rogerBeep == true)
        #expect(cp.settings.displayMode == .name)
        #expect(cp.settings.bootMessage == "UV-88")
    }
}
