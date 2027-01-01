import SwiftUI

struct HelpView: View {
    enum Topic: String, CaseIterable, Identifiable {
        case start = "Start Here"
        case gmrs = "GMRS & FRS"
        case repeaters = "Repeaters & Codes"
        case backups = "Safety & Backups"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .start: "flag"
            case .gmrs: "antenna.radiowaves.left.and.right"
            case .repeaters: "dot.radiowaves.left.and.right"
            case .backups: "shield.checkered"
            }
        }
    }

    @State private var topic: Topic = .start

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MacGMRS Field Guide").font(.title2.weight(.semibold))
                    Text("Plain-English guide to everyday GMRS & FRS radios — camping, trails, road trips, repeaters, and safe backups.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    ForEach(Topic.allCases) { item in
                        Button {
                            topic = item
                        } label: {
                            Label(item.rawValue, systemImage: item.icon)
                                .font(.callout.weight(topic == item ? .semibold : .regular))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(topic == item ? .accentColor : .gray.opacity(0.35))
                    }
                }
            }
            .padding(20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch topic {
                    case .start: startSection
                    case .gmrs: gmrsSection
                    case .repeaters: repeaterSection
                    case .backups: backupsSection
                    }
                }
                .padding(20)
                .frame(maxWidth: 820, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var startSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("First 2 minutes with MacGMRS", icon: "1.circle") {
                bullet("Plug your FTDI USB programming cable firmly into your radio's side accessory port.")
                bullet("Power the radio **ON** and click **Read Radio**. MacGMRS saves a SHA-256 golden backup automatically before you change anything.")
                bullet("Pick your channels, give them easy names (like `CAMP` or `TRAIL 1`), and set any repeater tones.")
                bullet("Click **Write Changes** to preview every change before it touches your radio.")
            }
            guideCard("Do I need a license?", icon: "checkmark.seal") {
                bullet("**FRS** (blister-pack walkie-talkies): No license needed — max 2 W, fixed antenna.")
                bullet("**GMRS**: One easy FCC fee covers **your entire immediate family for 10 years** — **no test required!** Unlocks higher power, removable antennas, and long-range repeaters.")
                bullet("Say your GMRS callsign every **15 minutes** and when you wrap up a conversation.")
            }
        }
    }

    private var gmrsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Which channel should I use? (Part 95E)", icon: "antenna.radiowaves.left.and.right") {
                kvRow("CH 1–7", "Everyday shared GMRS/FRS channels (up to **5 W** on GMRS handhelds; 2 W FRS).")
                kvRow("CH 8–14", "Low-power short-range channels (**0.5 W max**, narrowband only) — great around camp.")
                kvRow("CH 15–22", "Primary GMRS simplex channels (up to **5 W** handheld, 50 W mobile/base).")
                kvRow("CH 15R–22R", "GMRS **repeater** channels — talk across town or across a valley.")
                kvRow("NOAA WX", "Listen-only weather alerts (`162.400–162.550 MHz`). Transmit is always locked out.")
            }
        }
    }

    private var repeaterSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("How GMRS repeaters turn 1 mile into 30 miles", icon: "dot.radiowaves.left.and.right") {
                Text("A repeater sits high on a hill, tower, or ridge. It listens on **`467.xxx MHz`** and rebroadcasts loudly on **`462.xxx MHz`** (`+5.000 MHz` input shift) so your whole group can stay in touch over terrain.")
            }
            guideCard("Privacy codes / CTCSS tones — what they really do", icon: "lock.open") {
                bullet("They do **not** make calls secret — anyone listening without a code hears everything.")
                bullet("Repeaters use a **CTCSS tone** (often shown as a code number like **23 = 146.2 Hz**) as a **doorbell** to open the repeater.")
                bullet("If a repeater seems quiet, leave **RX Tone Off** while testing and double-check that your **TX Tone** matches the repeater owner's published tone.")
            }
            guideCard("Sharing channel lists (CHIRP CSV)", icon: "tablecells") {
                Text("Use **File › Import CHIRP CSV…** and **Export CHIRP CSV…** to share trail or family presets with friends in seconds.")
            }
        }
    }

    private var backupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Golden Backups & built-in rule checks", icon: "shield.checkered") {
                bullet("MacGMRS automatically saves a SHA-256 verified backup before every write so you can always restore a radio to how it started.")
                bullet("Built-in **Part 95E validation** warns about illegal transmit settings (for example high power on `CH 8–14`, missing `+5 MHz` repeater offsets, or TX on NOAA weather channels).")
                bullet("Some GMRS radios reset their active A/B display slot to **band B** after programming — set both A and B to your favorite channel if you want it to wake up there.")
            }
            guideCard("Quick glossary", icon: "book") {
                kvRow("Simplex", "Radio-to-radio directly — no tower needed, best line-of-sight.")
                kvRow("Repeater", "A high-elevation relay station that extends range drastically.")
                kvRow("CTCSS / DCS", "Sub-audible tones (“privacy codes”) used to filter chatter or open repeaters.")
                kvRow("TOT", "Time-Out Timer — stops a stuck button in your backpack from jamming the channel.")
            }
        }
    }

    private func guideCard<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Label(title, systemImage: icon).font(.headline)
                content().font(.callout)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•").foregroundStyle(.secondary)
            Text(LocalizedStringKey(text))
        }
    }

    private func kvRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(key)
                .font(.callout.weight(.semibold).monospaced())
                .frame(width: 120, alignment: .leading)
            Text(LocalizedStringKey(value))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
