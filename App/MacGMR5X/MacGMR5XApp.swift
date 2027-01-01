import SwiftUI

@main
struct MacGMR5XApp: App {
    @State private var model = WorkspaceModel()

    var body: some Scene {
        WindowGroup("MacGMR5X") {
            ContentView()
                .environment(model)
                .frame(minWidth: 1020, minHeight: 680)
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Factory Preset") { model.loadFactoryPreset() }
                    .keyboardShortcut("n", modifiers: .command)
                Button("Open Codeplug…") { model.openCodeplugPanel() }
                    .keyboardShortcut("o", modifiers: .command)
                Divider()
                Button("Save Codeplug") { model.saveCodeplug() }
                    .keyboardShortcut("s", modifiers: .command)
                Button("Save Codeplug As…") { model.saveCodeplugAsPanel() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                Divider()
                Button("Import CHIRP CSV…") { model.importCHIRPPANEL() }
                Button("Export CHIRP CSV…") { model.exportCHIRPPanel() }
            }
            CommandMenu("Radio") {
                Button("Read from Simulator") { Task { await model.readFromSimulator() } }
                Button("Write Changes…") { model.showWriteSheet = true }
                    .disabled(model.diff.isEmpty)
                Divider()
                Button("Back Up Codeplug Now") { model.backupNow() }
                Button("Refresh Serial Ports") { model.refreshSerialPorts() }
            }
            CommandGroup(replacing: .help) {
                Button("MacGMR5X Field Guide") { model.selection = .help }
                    .keyboardShortcut("?", modifiers: .command)
            }
        }
    }
}
