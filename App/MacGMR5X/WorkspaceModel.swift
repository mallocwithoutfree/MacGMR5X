import AppKit
import Foundation
import GMR5XCore
import Observation
import UniformTypeIdentifiers

enum SidebarDestination: Hashable {
    case channels(ChannelBank)
    case settings
    case backups
    case probe
    case help
}

struct LogLine: Identifiable, Sendable {
    let id = UUID()
    let time = Date()
    let text: String
}

@MainActor
@Observable
final class WorkspaceModel {
    var selection: SidebarDestination = .channels(.all)
    var codeplug: GMR5XCodeplug
    var baseline: GMR5XCodeplug
    var currentFileURL: URL?
    var selectedChannelID: Int? = 1
    var searchText = ""
    var showEmptySlots = false
    var showWriteSheet = false

    // Serial & probe state
    var serialPorts: [SerialPortInfo] = []
    var selectedPortPath: String?
    var isProbing = false
    var probeExchanges: [ProbeExchange] = []
    var probeError: String?

    // Backup & simulator state
    var backups: [GoldenBackup] = []
    var busyMessage: String?
    var alertMessage: String?
    var log: [LogLine] = []

    let backupStore = GoldenBackupStore()
    private let simulator = SimulatedRadioProtocol()
    private var liveProtocol: THUV88Protocol?
    private(set) var lastRawImage: Data?
    private(set) var lastSourceIsHardware = false

    var hasLivePort: Bool {
        selectedPortPath != nil
    }

    var canWriteHardware: Bool {
        selectedPortPath != nil && lastRawImage != nil && lastSourceIsHardware
    }

    init() {
        let preset = GMR5XCodeplug.factoryPreset()
        self.codeplug = preset
        self.baseline = preset
        refreshSerialPorts()
        refreshBackups()
        note("Loaded GMR5-X factory preset (\(preset.populatedChannels.count) channels / 200 slots).")
    }

    var diff: CodeplugDiff {
        CodeplugDiff.between(baseline, codeplug)
    }

    var isDirty: Bool {
        !diff.isEmpty
    }

    var validationIssues: [GMRSBandPlan.ValidationIssue] {
        codeplug.validationIssues
    }

    var errorCount: Int {
        validationIssues.filter { $0.severity == .error }.count
    }

    var warningCount: Int {
        validationIssues.filter { $0.severity == .warning }.count
    }

    func channels(for bank: ChannelBank) -> [GMR5XChannel] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return codeplug.channels.filter { ch in
            if ch.isEmpty && !showEmptySlots && bank == .all && query.isEmpty { return false }
            if ch.isEmpty && bank != .all { return false }
            if bank != .all && ch.bank != bank { return false }
            guard !query.isEmpty else { return true }
            let freq = GMRSBandPlan.formatFrequency(ch.rxFrequencyMHz)
            return ch.name.lowercased().contains(query)
                || freq.contains(query)
                || String(ch.number).contains(query)
                || ch.notes.lowercased().contains(query)
                || ch.rxTone.displayText.lowercased().contains(query)
                || ch.txTone.displayText.lowercased().contains(query)
        }
    }

    func bindingForChannel(_ number: Int) -> Int? {
        guard (1...GMR5XChannel.maxChannels).contains(number) else { return nil }
        return number - 1
    }

    func addChannelInFirstEmptySlot() {
        guard let idx = codeplug.channels.firstIndex(where: { $0.isEmpty }) else {
            alertMessage = "All 200 channel slots are already in use."
            return
        }
        let number = idx + 1
        codeplug.channels[idx] = GMR5XChannel(
            number: number,
            name: "CH \(number)",
            rxFrequencyMHz: 462.5625,
            duplex: .none,
            offsetMHz: 0,
            power: .high,
            bandwidth: .wide,
            notes: ""
        )
        selectedChannelID = number
        note("Added new channel at slot \(number).")
    }

    func clearChannel(_ number: Int) {
        guard let idx = bindingForChannel(number) else { return }
        codeplug.channels[idx] = .empty(number: number)
        note("Cleared channel slot \(number).")
    }

    func duplicateChannel(_ number: Int) {
        guard let srcIdx = bindingForChannel(number),
              let dstIdx = codeplug.channels.firstIndex(where: { $0.isEmpty }) else {
            alertMessage = "No empty channel slot available."
            return
        }
        var copy = codeplug.channels[srcIdx]
        copy.number = dstIdx + 1
        codeplug.channels[dstIdx] = copy
        selectedChannelID = copy.number
        note("Duplicated CH \(number) to CH \(copy.number).")
    }

    // MARK: File I/O

    func loadFactoryPreset() {
        let preset = GMR5XCodeplug.factoryPreset()
        codeplug = preset
        baseline = preset
        currentFileURL = nil
        selectedChannelID = 1
        note("Reset to factory preset.")
    }

    func openCodeplugPanel() {
        let panel = NSOpenPanel()
        panel.title = "Open GMR5-X Codeplug"
        panel.allowedContentTypes = [UTType.json, UTType(filenameExtension: "gmr5x") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let loaded = try GMR5XCodeplug.decodeJSON(data)
            codeplug = loaded
            baseline = loaded
            currentFileURL = url
            selectedChannelID = loaded.populatedChannels.first?.number ?? 1
            note("Opened \(url.lastPathComponent) (\(loaded.populatedChannels.count) channels).")
        } catch {
            alertMessage = "Could not open codeplug: \(error.localizedDescription)"
        }
    }

    func saveCodeplug() {
        guard let url = currentFileURL else {
            saveCodeplugAsPanel()
            return
        }
        writeCodeplug(to: url)
    }

    func saveCodeplugAsPanel() {
        let panel = NSSavePanel()
        panel.title = "Save GMR5-X Codeplug"
        panel.nameFieldStringValue = currentFileURL?.lastPathComponent ?? "gmr5x-channels.gmr5x"
        panel.allowedContentTypes = [UTType(filenameExtension: "gmr5x") ?? .json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        writeCodeplug(to: url)
    }

    private func writeCodeplug(to url: URL) {
        do {
            codeplug.modifiedAt = Date()
            let data = try codeplug.encodeJSON()
            try data.write(to: url, options: .atomic)
            currentFileURL = url
            baseline = codeplug
            note("Saved \(url.lastPathComponent).")
        } catch {
            alertMessage = "Could not save codeplug: \(error.localizedDescription)"
        }
    }

    func importCHIRPPANEL() {
        let panel = NSOpenPanel()
        panel.title = "Import CHIRP CSV"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            let imported = try CHIRPCsv.parse(text)
            var applied = 0
            for ch in imported where (1...GMR5XChannel.maxChannels).contains(ch.number) {
                codeplug.channels[ch.number - 1] = ch
                applied += 1
            }
            note("Imported \(applied) channels from \(url.lastPathComponent).")
        } catch {
            alertMessage = "Could not import CSV: \(error.localizedDescription)"
        }
    }

    func exportCHIRPPanel() {
        let panel = NSSavePanel()
        panel.title = "Export CHIRP CSV"
        panel.nameFieldStringValue = "gmr5x-channels.csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let csv = CHIRPCsv.export(codeplug.channels)
            try Data(csv.utf8).write(to: url, options: .atomic)
            note("Exported \(codeplug.populatedChannels.count) channels to \(url.lastPathComponent).")
        } catch {
            alertMessage = "Could not export CSV: \(error.localizedDescription)"
        }
    }

    // MARK: Backups

    func refreshBackups() {
        backups = backupStore.list()
    }

    @discardableResult
    func backupNow(label: String = "Manual backup") -> GoldenBackup? {
        do {
            let backup = try backupStore.saveCodeplug(codeplug, label: label)
            refreshBackups()
            note("Saved verified backup \(backup.fileName) (\(backup.sha256.prefix(12))…).")
            return backup
        } catch {
            alertMessage = "Backup failed: \(error.localizedDescription)"
            return nil
        }
    }

    func restoreBackup(_ backup: GoldenBackup) {
        do {
            let loaded = try backupStore.loadCodeplug(for: backup)
            codeplug = loaded
            selectedChannelID = loaded.populatedChannels.first?.number ?? 1
            note("Loaded verified backup \(backup.fileName) into editor (review diff before writing).")
        } catch {
            alertMessage = "Restore failed: \(error.localizedDescription)"
        }
    }

    func revealBackupsFolder() {
        try? FileManager.default.createDirectory(at: backupStore.directory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(backupStore.directory)
    }

    // MARK: Live radio (TH-UV88 / UV3X at 57600 8N1)

    func readFromRadio() async {
        guard let portPath = selectedPortPath else {
            alertMessage = "Connect the GMR5-X USB-C K1 cable and click Refresh."
            return
        }
        busyMessage = "Reading GMR5-X over \(portPath)…"
        defer { busyMessage = nil }
        do {
            let proto = THUV88Protocol(portPath: portPath)
            let (read, raw) = try await proto.readCodeplug()
            if let raw {
                let golden = try backupStore.saveRawImage(raw, label: "Golden EEPROM (GMR5-X read)")
                note("Saved verified raw golden backup \(golden.fileName) (\(golden.sha256.prefix(12))…).")
                lastRawImage = raw
            }
            liveProtocol = proto
            lastSourceIsHardware = true
            codeplug = read
            baseline = read
            selectedChannelID = read.populatedChannels.first?.number ?? 1
            refreshBackups()
            note("Read \(read.populatedChannels.count) active channels from GMR5-X.")
        } catch {
            alertMessage = "Read from GMR5-X failed: \(error.localizedDescription)"
            note("Live read failed: \(error.localizedDescription)")
        }
    }

    func writeToRadio() async {
        guard let portPath = selectedPortPath, let baseRaw = lastRawImage else {
            alertMessage = "Read from your GMR5-X first so MacGMR5X can save a verified raw backup and preserve untouched calibration bytes."
            return
        }
        busyMessage = "Backing up and writing to GMR5-X…"
        defer { busyMessage = nil }
        do {
            let golden = try backupStore.saveRawImage(baseRaw, label: "Pre-write raw backup (GMR5-X)")
            let patched = try THUV88MemoryMap.encode(codeplug, onto: baseRaw)
            let proto = THUV88Protocol(portPath: portPath)
            try await proto.writeRawImage(patched)
            lastRawImage = patched
            liveProtocol = proto
            baseline = codeplug
            refreshBackups()
            showWriteSheet = false
            note("Backed up (\(golden.sha256.prefix(10))…) and wrote \(codeplug.populatedChannels.count) channels to GMR5-X.")
        } catch {
            alertMessage = "Write to GMR5-X failed: \(error.localizedDescription)"
            note("Live write failed: \(error.localizedDescription)")
        }
    }

    // MARK: Simulator read / write

    func readFromSimulator() async {
        busyMessage = "Reading from simulated GMR5-X…"
        defer { busyMessage = nil }
        do {
            let (read, _) = try await simulator.readCodeplug()
            _ = try backupStore.saveCodeplug(read, label: "Pre-edit snapshot (Simulator)")
            refreshBackups()
            codeplug = read
            baseline = read
            note("Read \(read.populatedChannels.count) channels from Simulated GMR5-X and saved verified backup.")
        } catch {
            alertMessage = "Read failed: \(error.localizedDescription)"
        }
    }

    func writeToSimulator() async {
        busyMessage = "Backing up and writing to simulated GMR5-X…"
        defer { busyMessage = nil }
        do {
            // Always save verified baseline backup before writing.
            let b = try backupStore.saveCodeplug(baseline, label: "Pre-write backup (Simulator)")
            try await simulator.writeCodeplug(codeplug)
            baseline = codeplug
            refreshBackups()
            showWriteSheet = false
            note("Backed up (\(b.sha256.prefix(10))…) and wrote \(codeplug.populatedChannels.count) channels to Simulated GMR5-X.")
        } catch {
            alertMessage = "Write failed: \(error.localizedDescription)"
        }
    }

    // MARK: Serial & Protocol Probe

    func refreshSerialPorts() {
        serialPorts = RawSerialPort.availablePorts()
        if selectedPortPath == nil || !serialPorts.contains(where: { $0.path == selectedPortPath }) {
            selectedPortPath = serialPorts.first(where: \.isLikelyProgrammingCable)?.path ?? serialPorts.first?.path
        }
    }

    func runProbe() async {
        guard let portPath = selectedPortPath else {
            probeError = "Connect a USB-C K1 programming cable and click Refresh."
            return
        }
        probeError = nil
        probeExchanges = []
        isProbing = true
        defer { isProbing = false }
        note("Starting read-only handshake probe on \(portPath)…")
        do {
            _ = try await ProtocolProbe.run(portPath: portPath) { [weak self] exchange in
                await MainActor.run {
                    self?.probeExchanges.append(exchange)
                }
            }
            let hits = probeExchanges.filter(\.gotReply).count
            note("Probe complete: \(hits)/\(probeExchanges.count) replies.")
        } catch {
            probeError = error.localizedDescription
            note("Probe failed: \(error.localizedDescription)")
        }
    }

    func exportProbeLog() {
        let panel = NSSavePanel()
        panel.title = "Save Probe Transcript"
        panel.nameFieldStringValue = "gmr5x-probe.jsonl"
        panel.allowedContentTypes = [UTType(filenameExtension: "jsonl") ?? .plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try ProtocolProbe.writeJSONL(probeExchanges, to: url)
            note("Saved probe transcript to \(url.lastPathComponent).")
        } catch {
            alertMessage = "Could not save transcript: \(error.localizedDescription)"
        }
    }

    func note(_ text: String) {
        log.insert(LogLine(text: text), at: 0)
        if log.count > 200 { log.removeLast() }
    }
}
