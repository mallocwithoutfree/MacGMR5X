import GMR5XCore
import SwiftUI

struct WriteConfirmSheet: View {
    @Environment(WorkspaceModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let diff = model.diff
        let errors = model.validationIssues.filter { $0.severity == .error }

        VStack(alignment: .leading, spacing: 16) {
            Label("Review Changes Before Writing", systemImage: "arrow.up.doc.fill")
                .font(.title3.weight(.semibold))

            StatusLine(
                kind: errors.isEmpty ? .neutral : .problem,
                text: errors.isEmpty
                    ? "Target: Simulated GMR5-X. A verified golden backup is saved automatically before writing. Live hardware writes unlock after the K1 cable capture."
                    : "Fix \(errors.count) FCC Part 95E error\(errors.count == 1 ? "" : "s") before writing."
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !errors.isEmpty {
                        Panel(title: "Blocking Errors", symbol: "xmark.octagon.fill") {
                            ForEach(errors) { err in
                                Text("CH \(err.channelNumber): \(err.message)")
                                    .font(.callout).foregroundStyle(.red)
                            }
                        }
                    }

                    if !diff.channelChanges.isEmpty {
                        Panel(title: "Channel Changes (\(diff.channelChanges.count))", symbol: "list.bullet") {
                            ForEach(diff.channelChanges) { change in
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    PillBadge(
                                        label: change.kind.rawValue,
                                        color: change.kind == .cleared ? .red : (change.kind == .added ? .green : .orange)
                                    )
                                    Text(change.summary).font(.callout.monospacedDigit())
                                }
                            }
                        }
                    }

                    if !diff.settingChanges.isEmpty {
                        Panel(title: "Setting Changes (\(diff.settingChanges.count))", symbol: "slider.horizontal.3") {
                            ForEach(diff.settingChanges, id: \.self) { line in
                                Text(line).font(.callout)
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 360)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                Button {
                    Task { await model.writeToSimulator() }
                } label: {
                    Label("Back Up & Write (Simulator)", systemImage: "checkmark.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!errors.isEmpty || diff.isEmpty || model.busyMessage != nil)
            }
        }
        .padding(20)
        .frame(width: 580)
    }
}
