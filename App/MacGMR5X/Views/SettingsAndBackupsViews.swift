import GMR5XCore
import SwiftUI

struct RadioSettingsView: View {
    @Environment(WorkspaceModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Radio Settings").font(.title2.weight(.semibold))
                Text("Audio, transmit, scan, work-mode, display, key-lock, and boot message settings read and write directly on the GMR5-X (B1.93 / TH-UV88).")
                    .font(.callout).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), alignment: .top)], spacing: 16) {
                    Panel(title: "Audio, Squelch & VOX", symbol: "speaker.wave.2") {
                        Stepper("Squelch level: \(model.codeplug.settings.squelchLevel == 0 ? "Off" : "\(model.codeplug.settings.squelchLevel)")",
                                value: $model.codeplug.settings.squelchLevel, in: 0...9)
                        Toggle("VOX hands-free transmit", isOn: $model.codeplug.settings.voxEnabled)
                        Stepper("VOX sensitivity: \(model.codeplug.settings.voxLevel)", value: $model.codeplug.settings.voxLevel, in: 1...7)
                        Stepper(String(format: "VOX delay: %.1f s", model.codeplug.settings.voxDelaySeconds),
                                value: $model.codeplug.settings.voxDelaySeconds, in: 0.5...5.0, step: 0.5)
                        Toggle("Roger beep", isOn: $model.codeplug.settings.rogerBeep)
                        Toggle("Key beep", isOn: $model.codeplug.settings.keyBeep)
                        Toggle("Voice prompts", isOn: $model.codeplug.settings.voicePrompts)
                        Toggle("Radio monitor (FM dual wait)", isOn: $model.codeplug.settings.radioMonitor)
                        Toggle("Squelch tail elimination", isOn: $model.codeplug.settings.tailElimination)
                    }

                    Panel(title: "Transmit, Scan & Work Mode", symbol: "dot.radiowaves.left.and.right") {
                        Stepper("Timeout timer: \(model.codeplug.settings.timeOutTimerSeconds == 0 ? "Off" : "\(model.codeplug.settings.timeOutTimerSeconds) s")",
                                value: $model.codeplug.settings.timeOutTimerSeconds, in: 0...270, step: 30)
                        Picker("Priority transmit", selection: $model.codeplug.settings.priorityTransmit) {
                            ForEach(PriorityTransmitMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        Picker("Scan resume", selection: $model.codeplug.settings.scanResume) {
                            ForEach(ScanResumeMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        Toggle("Dual watch (A/B)", isOn: $model.codeplug.settings.dualWatch)
                        Stepper("Default CH A (slot): \(model.codeplug.settings.defaultChannelA)", value: $model.codeplug.settings.defaultChannelA, in: 1...200)
                        Toggle("Band A in Channel (MR) mode", isOn: $model.codeplug.settings.channelModeA)
                        Stepper("Default CH B (slot): \(model.codeplug.settings.defaultChannelB)", value: $model.codeplug.settings.defaultChannelB, in: 1...200)
                        Toggle("Band B in Channel (MR) mode", isOn: $model.codeplug.settings.channelModeB)
                        Text("Note: GMR5-X B1.93 resets the A/B band selector to B when exiting write mode, so Default CH B appears right after programming.")
                            .font(.caption).foregroundStyle(.secondary)
                    }

                    Panel(title: "Display, Power & Key Lock", symbol: "battery.100") {
                        Picker("Display mode", selection: $model.codeplug.settings.displayMode) {
                            ForEach(DisplayMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        Picker("LED backlight mode", selection: $model.codeplug.settings.ledMode) {
                            ForEach(LEDDisplayMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        Picker("Intro screen", selection: $model.codeplug.settings.introScreenMode) {
                            ForEach(IntroScreenMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        TextField("Boot message line 1 (max 15)", text: $model.codeplug.settings.bootMessage)
                            .textFieldStyle(.roundedBorder)
                        TextField("Boot message line 2 (max 15)", text: $model.codeplug.settings.bootMessageLine2)
                            .textFieldStyle(.roundedBorder)
                        Picker("Battery save", selection: $model.codeplug.settings.batterySaveRatio) {
                            Text("Off").tag(0)
                            Text("1:1").tag(1)
                            Text("1:2").tag(2)
                            Text("1:4").tag(3)
                        }
                        Toggle("Auto key lock", isOn: $model.codeplug.settings.autoKeyLock)
                        Picker("Key lock mode", selection: $model.codeplug.settings.keyLockMode) {
                            ForEach(KeyLockMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                    }

                    Panel(title: "Side Keys & .gmr5x Only", symbol: "button.horizontal") {
                        Text("Not yet confirmed in GMR5-X B1.93 EEPROM (saved in .gmr5x files only; left untouched on radio write).")
                            .font(.caption).foregroundStyle(.secondary)
                        Picker("P1 short press", selection: $model.codeplug.settings.p1Short) {
                            ForEach(SideKeyAction.allCases) { a in Text(a.rawValue).tag(a) }
                        }
                        Picker("P1 long press", selection: $model.codeplug.settings.p1Long) {
                            ForEach(SideKeyAction.allCases) { a in Text(a.rawValue).tag(a) }
                        }
                        Picker("P2 short press", selection: $model.codeplug.settings.p2Short) {
                            ForEach(SideKeyAction.allCases) { a in Text(a.rawValue).tag(a) }
                        }
                        Picker("P2 long press", selection: $model.codeplug.settings.p2Long) {
                            ForEach(SideKeyAction.allCases) { a in Text(a.rawValue).tag(a) }
                        }
                        Toggle("NOAA Weather Alert", isOn: $model.codeplug.settings.weatherAlert)
                        Toggle("Bluetooth headsets", isOn: $model.codeplug.settings.bluetoothEnabled)
                    }
                }
            }
            .padding(20)
        }
    }
}

struct BackupsView: View {
    @Environment(WorkspaceModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Golden Backups").font(.title2.weight(.semibold))
                    Spacer()
                    Button { model.backupNow() } label: { Label("Back Up Now", systemImage: "externaldrive.badge.plus") }
                    Button("Show in Finder") { model.revealBackupsFolder() }
                }

                Panel(title: "Saved snapshots (SHA-256 verified)", symbol: "checkmark.shield") {
                    if model.backups.isEmpty {
                        Text("No backups yet. MacGMR5X automatically saves a verified backup before every write.")
                            .font(.callout).foregroundStyle(.secondary)
                    } else {
                        ForEach(model.backups) { backup in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 8) {
                                        Text(backup.label).font(.headline)
                                        PillBadge(label: backup.kind == .rawImage ? "RAW EEPROM" : "Codeplug",
                                                  color: backup.kind == .rawImage ? .purple : .blue)
                                    }
                                    Text("\(backup.createdAt, format: .dateTime.year().month().day().hour().minute().second()) · \(backup.byteCount) bytes · SHA-256 \(backup.sha256.prefix(16))…")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if backup.kind == .codeplug {
                                    Button("Load into Editor") { model.restoreBackup(backup) }
                                        .controlSize(.small)
                                }
                            }
                            if backup.id != model.backups.last?.id { Divider() }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

struct ProbeLabView: View {
    @Environment(WorkspaceModel.self) private var model

    var body: some View {
        @Bindable var model = model
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Radio & Protocol Probe").font(.title2.weight(.semibold))

                Panel(title: "Connection", symbol: "cable.connector") {
                    StatusLine(
                        kind: model.hasLivePort ? .good : .neutral,
                        text: model.hasLivePort
                            ? "GMR5-X driver ready: TYT TH-UV88 protocol (UV3X) at 57600 8N1. Read always saves a verified raw golden backup first."
                            : "Connect your FTDI USB-C K1 programming cable and click Refresh to read from the GMR5-X."
                    )
                    HStack {
                        Picker("Serial Port", selection: $model.selectedPortPath) {
                            if model.serialPorts.isEmpty {
                                Text("No USB-serial cable detected").tag(String?.none)
                            }
                            ForEach(model.serialPorts) { port in
                                Text("\(port.displayTitle) — \(port.chipsetLabel)").tag(Optional(port.path))
                            }
                        }
                        Button { model.refreshSerialPorts() } label: { Label("Refresh", systemImage: "arrow.clockwise") }
                    }
                    HStack(spacing: 12) {
                        Button {
                            Task { await model.readFromRadio() }
                        } label: {
                            Label("Read GMR5-X", systemImage: "arrow.down.doc.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.busyMessage != nil || model.selectedPortPath == nil)

                        Button {
                            Task { await model.runProbe() }
                        } label: {
                            Label(model.isProbing ? "Probing…" : "Run Read-Only Probe", systemImage: "waveform.path.ecg")
                        }
                        .disabled(model.isProbing || model.selectedPortPath == nil)

                        Button("Export JSONL…") { model.exportProbeLog() }
                            .disabled(model.probeExchanges.isEmpty)
                    }
                    if let error = model.probeError {
                        StatusLine(kind: .problem, text: error)
                    }
                    Text("Only sends read-only identification handshakes across 9600–115200 baud. Never writes or erases radio memory.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                if !model.probeExchanges.isEmpty {
                    Panel(title: "Probe Transcript", symbol: "terminal") {
                        ForEach(model.probeExchanges) { ex in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                PillBadge(label: ex.gotReply ? "REPLY" : "silent",
                                          color: ex.gotReply ? .green : .secondary)
                                Text("\(ex.baudRate)").font(.caption.monospacedDigit()).frame(width: 50, alignment: .trailing)
                                Text(ex.probeName).font(.callout).frame(width: 170, alignment: .leading)
                                Text(ex.gotReply ? "\(ex.rxHex)  (\(ex.rxASCII))" : "—")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(ex.gotReply ? .primary : .tertiary)
                                    .textSelection(.enabled)
                                Spacer()
                            }
                        }
                    }
                }

                Panel(title: "Activity Log", symbol: "list.bullet.rectangle") {
                    ForEach(model.log.prefix(15)) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(line.time, format: .dateTime.hour().minute().second())
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Text(line.text).font(.callout).textSelection(.enabled)
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
