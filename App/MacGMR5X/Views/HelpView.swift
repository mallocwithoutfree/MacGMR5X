import SwiftUI

struct HelpView: View {
    enum Topic: String, CaseIterable, Identifiable {
        case start = "Start Here"
        case gmrs = "GMRS & FRS"
        case repeaters = "Repeaters & Tones"
        case backups = "Settings & Backups"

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
                    Text("MacGMR5X Field Guide").font(.title2.weight(.semibold))
                    Text("Plain-English guide to the Rugged Radios GMR5-X, GMRS rules, repeaters, tones, and safe backups.")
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
            guideCard("First 2 minutes with MacGMR5X", icon: "1.circle") {
                bullet("Plug your FTDI Kenwood 2-pin (K1) USB-C cable firmly into the side port of the GMR5-X (seat the plug all the way in).")
                bullet("Power the radio **ON** and click **Read Radio** — MacGMR5X speaks `TH-UV88` clone protocol at **57600 8N1** and saves a SHA-256 golden raw backup automatically.")
                bullet("Edit channels, names, CTCSS/DCS tones, or radio settings.")
                bullet("Click **Write Changes** to preview the exact diff, then **Back Up & Write**. MacGMR5X preserves factory bytes it doesn't edit.")
            }
            guideCard("A/B dual-band quirk on firmware B1.93", icon: "info.circle") {
                Text("When leaving clone-write mode, Rugged GMR5-X firmware `B1.93` resets the active display pointer (`0x1143`) back to **band B** (`mrBch`). Set both `A` and `B` channel selectors to your preferred channel (for example **CH 8 / CTCSS 23**) in **Settings** so the radio always wakes up right where you expect.")
            }
        }
    }

    private var gmrsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("GMRS vs FRS channels (Part 95E)", icon: "antenna.radiowaves.left.and.right") {
                kvRow("CH 1–7", "Shared GMRS/FRS simplex (462 MHz). GMRS license allows up to **5 W**; narrow/wide per Part 95E.")
                kvRow("CH 8–14", "Shared low-power simplex (467 MHz). **0.5 W max** and **12.5 kHz narrowband only** (enforced by MacGMR5X validator).")
                kvRow("CH 15–22", "GMRS primary simplex (462 MHz). Up to **50 W** on mobile/base, 5 W handheld.")
                kvRow("CH 15R–22R", "GMRS **repeater** pairs (RX `462.xxx`, TX `+5.000 MHz` on `467.xxx`).")
                kvRow("NOAA WX", "Receive-only weather broadcasts (`162.400–162.550 MHz`). TX is always locked out.")
            }
            guideCard("Licensing & ID etiquette", icon: "person.text.rectangle") {
                bullet("US GMRS requires an **FCC GMRS license** (no exam; covers your whole immediate family for 10 years).")
                bullet("Identify with your GMRS callsign **every 15 minutes** and at the **end of a conversation**.")
            }
        }
    }

    private var repeaterSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("How GMRS repeaters work", icon: "dot.radiowaves.left.and.right") {
                Text("A repeater sits high on a tower or ridge. It listens on **`467.xxx MHz`**, re-transmits at high power on **`462.xxx MHz`** (`-5.000 MHz` shift), and turns a 1-mile handheld into a 20–50 mile radio.")
            }
            guideCard("What CTCSS / DCS “privacy codes” actually do", icon: "lock.open") {
                bullet("They are **not private** — anyone listening with tone off hears everything!")
                bullet("Repeaters use a **CTCSS tone** (e.g., `141.3 Hz`, `146.2 Hz` = GMRS code **23**) as a **doorbell**: only transmissions carrying the right tone open the repeater.")
                bullet("Setting **RX Tone** keeps your speaker quiet until someone else sends that same tone. When troubleshooting, leave **RX Tone Off** so you hear everything.")
                bullet("Always double-check **both TX and RX tone** (or TX-only for split-tone repeaters) — mismatched CTCSS is the #1 reason people think a repeater is dead.")
            }
            guideCard("CHIRP CSV import & export", icon: "tablecells") {
                Text("Use **File › Import CHIRP CSV…** and **Export CHIRP CSV…** to share channel banks with CHIRP or move repeaters between rigs without retyping tones by hand.")
            }
        }
    }

    private var backupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Golden Backups & firmware note", icon: "shield.checkered") {
                bullet("Every live read and every write saves a SHA-256 verified raw dump inside `~/Library/Application Support/MacGMR5X/Backups/`.")
                bullet("MacGMR5X checks every channel against **FCC Part 95E** rules (no TX on NOAA WX, `0.5 W` / `12.5 kHz` on `CH 8–14`, valid `+5 MHz` repeater offsets).")
                bullet("Note on firmware: Rugged Radios does not publish user-flashable GMR5-X firmware updates, so MacGMR5X does **not** include a firmware flasher.")
            }
            guideCard("Quick glossary", icon: "book") {
                kvRow("CTCSS / PL", "Sub-audible analog tone (67.0–254.1 Hz) mapped to Rugged/Midland “code numbers” (e.g., code `23` = `146.2 Hz`).")
                kvRow("DCS", "Digital-coded squelch (e.g., `D023N` / `D023I`) — alternative to CTCSS.")
                kvRow("TOT", "Time-Out Timer — cuts off TX automatically if a button gets stuck in your pack.")
                kvRow("BCL", "Busy Channel Lockout — prevents accidentally keying up over someone else.")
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
