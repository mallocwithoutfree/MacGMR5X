import GMR5XCore
import SwiftUI

struct ChannelWorkspaceView: View {
    @Environment(WorkspaceModel.self) private var model
    let bank: ChannelBank

    var body: some View {
        @Bindable var model = model
        let rows = model.channels(for: bank)

        HSplitView {
            VStack(spacing: 0) {
                headerBar(count: rows.count)
                Divider()
                Table(rows, selection: $model.selectedChannelID) {
                    TableColumn("#") { ch in
                        Text("\(ch.number)")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .width(min: 36, ideal: 42, max: 52)

                    TableColumn("Name") { ch in
                        if ch.isEmpty {
                            Text("—").foregroundStyle(.tertiary)
                        } else {
                            HStack(spacing: 6) {
                                Text(ch.name.isEmpty ? "(unnamed)" : ch.name)
                                    .lineLimit(1)
                                if ch.validationIssues.contains(where: { $0.severity == .error }) {
                                    Image(systemName: "xmark.octagon.fill").foregroundStyle(.red).font(.caption)
                                } else if ch.validationIssues.contains(where: { $0.severity == .warning }) {
                                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).font(.caption)
                                }
                            }
                        }
                    }
                    .width(min: 95, ideal: 120)

                    TableColumn("RX (MHz)") { ch in
                        Text(ch.isEmpty ? "—" : GMRSBandPlan.formatFrequency(ch.rxFrequencyMHz))
                            .font(.body.monospacedDigit())
                            .foregroundStyle(ch.isEmpty ? .tertiary : .primary)
                    }
                    .width(min: 86, ideal: 94)

                    TableColumn("TX / Duplex") { ch in
                        if ch.isEmpty {
                            Text("—").foregroundStyle(.tertiary)
                        } else if let tx = ch.effectiveTXFrequencyMHz {
                            if ch.duplex == .none {
                                Text("Simplex").foregroundStyle(.secondary)
                            } else {
                                Text("\(GMRSBandPlan.formatFrequency(tx)) (\(ch.duplex.rawValue))")
                                    .font(.callout.monospacedDigit())
                            }
                        } else {
                            PillBadge(label: "RX Only", color: .blue)
                        }
                    }
                    .width(min: 95, ideal: 125)

                    TableColumn("RX Tone") { ch in
                        Text(ch.isEmpty ? "—" : ch.rxTone.shortText)
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(ch.rxTone == .none ? .secondary : .primary)
                    }
                    .width(min: 62, ideal: 70)

                    TableColumn("TX Tone") { ch in
                        Text(ch.isEmpty ? "—" : ch.txTone.shortText)
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(ch.txTone == .none ? .secondary : .primary)
                    }
                    .width(min: 62, ideal: 70)

                    TableColumn("Power") { ch in
                        if ch.isEmpty || ch.isReceiveOnly {
                            Text("—").foregroundStyle(.tertiary)
                        } else {
                            PillBadge(label: ch.power.rawValue,
                                      color: ch.power == .high ? .orange : (ch.power == .mid ? .yellow : .teal))
                        }
                    }
                    .width(min: 58, ideal: 66)

                    TableColumn("BW") { ch in
                        Text(ch.isEmpty ? "—" : (ch.bandwidth == .narrow ? "NFM" : "FM"))
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    .width(min: 44, ideal: 50)

                    TableColumn("Skip") { ch in
                        if !ch.isEmpty && ch.scanSkip {
                            Image(systemName: "forward.end.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .width(min: 38, ideal: 44)
                }
                .contextMenu(forSelectionType: Int.self) { ids in
                    if let id = ids.first {
                        Button("Duplicate to Empty Slot") { model.duplicateChannel(id) }
                        Button("Clear Channel", role: .destructive) { model.clearChannel(id) }
                    }
                }
                Divider()
                footerBar
            }
            .frame(minWidth: 560)

            inspector
                .frame(minWidth: 270, idealWidth: 300, maxWidth: 340)
        }
    }

    private func headerBar(count: Int) -> some View {
        @Bindable var model = model
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(bank.rawValue).font(.title3.weight(.semibold))
                Text("\(count) shown · \(model.codeplug.sourceDescription)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if bank == .all {
                Toggle("Show empty", isOn: $model.showEmptySlots)
                    .toggleStyle(.checkbox)
                    .font(.callout)
            }
            TextField("Filter channels…", text: $model.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 190)
            Button {
                model.addChannelInFirstEmptySlot()
            } label: {
                Label("Add", systemImage: "plus")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var footerBar: some View {
        HStack(spacing: 16) {
            if model.errorCount > 0 {
                StatusLine(kind: .problem, text: "\(model.errorCount) Part 95E error\(model.errorCount == 1 ? "" : "s")")
            } else if model.warningCount > 0 {
                StatusLine(kind: .attention, text: "\(model.warningCount) warning\(model.warningCount == 1 ? "" : "s")")
            } else {
                StatusLine(kind: .good, text: "All channels Part 95E compliant")
            }
            Spacer()
            if let last = model.log.first {
                Text(last.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(.bar)
    }

    @ViewBuilder
    private var inspector: some View {
        if let id = model.selectedChannelID,
           let idx = model.bindingForChannel(id) {
            ChannelInspectorView(channel: Binding(
                get: { model.codeplug.channels[idx] },
                set: { model.codeplug.channels[idx] = $0 }
            )) {
                model.duplicateChannel(id)
            } onClear: {
                model.clearChannel(id)
            }
        } else {
            ContentUnavailableView("Select a channel", systemImage: "slider.horizontal.below.rectangle",
                                   description: Text("Pick any row in the table to edit frequency, tones, power, and notes."))
        }
    }
}

private struct ChannelInspectorView: View {
    @Binding var channel: GMR5XChannel
    let onDuplicate: () -> Void
    let onClear: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Channel \(channel.number)")
                        .font(.headline.monospacedDigit())
                    Spacer()
                    if !channel.isEmpty {
                        Button { onDuplicate() } label: { Image(systemName: "plus.square.on.square") }
                            .help("Duplicate to first empty slot")
                        Button(role: .destructive) { onClear() } label: { Image(systemName: "trash") }
                            .help("Clear channel slot")
                    }
                }

                if channel.isEmpty {
                    Panel(title: "Empty Slot", symbol: "circle.dashed") {
                        Text("Assign a GMRS, repeater, or listen-only frequency.")
                            .font(.callout).foregroundStyle(.secondary)
                        Button("Fill with GMRS 1 (462.5625)") {
                            channel.name = "GMRS 1"
                            channel.rxFrequencyMHz = 462.5625
                            channel.duplex = .none
                            channel.power = .high
                            channel.bandwidth = .wide
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    Panel(title: "Identity", symbol: "tag") {
                        TextField("Name (max 10 chars)", text: $channel.name)
                            .textFieldStyle(.roundedBorder)
                        HStack {
                            Text("RX MHz").font(.callout).foregroundStyle(.secondary)
                            Spacer()
                            TextField("462.5625", value: $channel.rxFrequencyMHz, format: .number.precision(.fractionLength(4)))
                                .textFieldStyle(.roundedBorder)
                                .monospacedDigit()
                                .frame(width: 110)
                        }
                    }

                    Panel(title: "Transmit & Power", symbol: "bolt.horizontal") {
                        Picker("Duplex", selection: $channel.duplex) {
                            ForEach(Duplex.allCases) { d in Text(d.rawValue).tag(d) }
                        }
                        if channel.duplex == .plus || channel.duplex == .minus || channel.duplex == .split {
                            HStack {
                                Text(channel.duplex == .split ? "TX MHz" : "Offset MHz")
                                    .font(.callout).foregroundStyle(.secondary)
                                Spacer()
                                TextField("5.0000", value: $channel.offsetMHz, format: .number.precision(.fractionLength(4)))
                                    .textFieldStyle(.roundedBorder)
                                    .monospacedDigit()
                                    .frame(width: 110)
                            }
                        }
                        if !channel.isReceiveOnly {
                            Picker("Power", selection: $channel.power) {
                                ForEach(PowerLevel.allCases) { p in Text("\(p.rawValue) (\(p.wattsLabel))").tag(p) }
                            }
                            Picker("Bandwidth", selection: $channel.bandwidth) {
                                ForEach(Bandwidth.allCases) { b in Text("\(b.rawValue) (\(b.khzLabel))").tag(b) }
                            }
                            Toggle("Busy channel lockout", isOn: $channel.busyLockout)
                        }
                        Toggle("Skip during scan", isOn: $channel.scanSkip)
                    }

                    Panel(title: "Privacy Tones", symbol: "waveform") {
                        TonePickerRow(label: "RX Tone", tone: $channel.rxTone)
                        TonePickerRow(label: "TX Tone", tone: $channel.txTone)
                        if channel.txTone != .none && channel.rxTone == .none {
                            Button("Copy TX → RX") { channel.rxTone = channel.txTone }
                                .font(.caption)
                        }
                    }

                    if !channel.validationIssues.isEmpty {
                        Panel(title: "Validation", symbol: "shield.lefthalf.filled") {
                            ForEach(channel.validationIssues) { issue in
                                StatusLine(
                                    kind: issue.severity == .error ? .problem : .attention,
                                    text: issue.message
                                )
                            }
                        }
                    }

                    Panel(title: "Notes", symbol: "note.text") {
                        TextField("Optional note…", text: $channel.notes, axis: .vertical)
                            .lineLimit(2...5)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }
            .padding(14)
        }
        .background(.background)
    }
}

private struct TonePickerRow: View {
    let label: String
    @Binding var tone: ToneSetting

    enum Kind: String, CaseIterable {
        case none = "None"
        case ctcss = "CTCSS"
        case dcsN = "DCS (N)"
        case dcsI = "DCS (I)"
    }

    private var currentKind: Kind {
        switch tone {
        case .none: .none
        case .ctcss: .ctcss
        case let .dcs(_, p): p == .normal ? .dcsN : .dcsI
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker(label, selection: Binding(
                get: { currentKind },
                set: { newKind in
                    switch newKind {
                    case .none: tone = .none
                    case .ctcss: tone = .ctcss(GMRSBandPlan.ctcssTones.first { $0 == 88.5 } ?? 88.5)
                    case .dcsN: tone = .dcs(GMRSBandPlan.dcsCodes.first ?? 23, .normal)
                    case .dcsI: tone = .dcs(GMRSBandPlan.dcsCodes.first ?? 23, .inverted)
                    }
                }
            )) {
                ForEach(Kind.allCases, id: \.self) { k in Text(k.rawValue).tag(k) }
            }

            switch tone {
            case .none:
                EmptyView()
            case let .ctcss(hz):
                Picker("Hz", selection: Binding(
                    get: { hz },
                    set: { tone = .ctcss($0) }
                )) {
                    ForEach(GMRSBandPlan.ctcssTones, id: \.self) { t in
                        Text(String(format: "%.1f Hz", t)).tag(t)
                    }
                }
            case let .dcs(code, polarity):
                Picker("Code", selection: Binding(
                    get: { code },
                    set: { tone = .dcs($0, polarity) }
                )) {
                    ForEach(GMRSBandPlan.dcsCodes, id: \.self) { c in
                        Text(GMRSBandPlan.formatDCS(c, polarity: polarity)).tag(c)
                    }
                }
            }
        }
    }
}
