import GMR5XCore
import SwiftUI

struct ContentView: View {
    @Environment(WorkspaceModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            List(selection: $model.selection) {
                Section("Channels") {
                    ForEach(ChannelBank.allCases) { bank in
                        let count = model.codeplug.channels.filter {
                            !$0.isEmpty && (bank == .all || $0.bank == bank)
                        }.count
                        Label {
                            HStack {
                                Text(bank.rawValue)
                                Spacer()
                                Text("\(count)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: icon(for: bank))
                                .foregroundStyle(bank == .repeater ? Color.accentColor : .secondary)
                        }
                        .tag(SidebarDestination.channels(bank))
                    }
                }

                Section("Radio") {
                    Label("Settings", systemImage: "slider.horizontal.3")
                        .tag(SidebarDestination.settings)
                    Label {
                        HStack {
                            Text("Golden Backups")
                            Spacer()
                            Text("\(model.backups.count)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .tag(SidebarDestination.backups)
                    Label {
                        HStack {
                            Text("Radio & Probe")
                            if model.serialPorts.contains(where: \.isLikelyProgrammingCable) {
                                Spacer()
                                Circle().fill(.green).frame(width: 7, height: 7)
                            }
                        }
                    } icon: {
                        Image(systemName: "cable.connector")
                    }
                    .tag(SidebarDestination.probe)
                }

                Section("Help") {
                    Label("Field Guide", systemImage: "book")
                        .tag(SidebarDestination.help)
                }
            }
            .navigationSplitViewColumnWidth(min: 210, ideal: 235)
        } detail: {
            switch model.selection {
            case let .channels(bank):
                ChannelWorkspaceView(bank: bank)
            case .settings:
                RadioSettingsView()
            case .backups:
                BackupsView()
            case .probe:
                ProbeLabView()
            case .help:
                HelpView()
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    Task {
                        if model.hasLivePort {
                            await model.readFromRadio()
                        } else {
                            await model.readFromSimulator()
                        }
                    }
                } label: {
                    Label(model.hasLivePort ? "Read Radio" : "Read", systemImage: "arrow.down.doc")
                }
                .help(model.hasLivePort ? "Read live GMRS radio over USB-serial (saves golden raw backup)" : "Read codeplug from Simulator")
                .disabled(model.busyMessage != nil)

                Button {
                    model.showWriteSheet = true
                } label: {
                    Label(model.isDirty ? "Write Changes (\(model.diff.channelChanges.count + model.diff.settingChanges.count))" : "Write",
                          systemImage: "arrow.up.doc")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.diff.isEmpty || model.busyMessage != nil)
            }
        }
        .sheet(isPresented: $model.showWriteSheet) {
            WriteConfirmSheet()
                .environment(model)
        }
        .alert("MacGMRS", isPresented: Binding(
            get: { model.alertMessage != nil },
            set: { if !$0 { model.alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { model.alertMessage = nil }
        } message: {
            Text(model.alertMessage ?? "")
        }
    }

    private func icon(for bank: ChannelBank) -> String {
        switch bank {
        case .all: "list.bullet"
        case .gmrs: "antenna.radiowaves.left.and.right"
        case .repeater: "dot.radiowaves.left.and.right"
        case .listenOnly: "ear"
        case .weather: "cloud.bolt.rain"
        }
    }
}
