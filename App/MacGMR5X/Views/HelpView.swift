import SwiftUI

struct HelpView: View {
    enum Topic: String, CaseIterable, Identifiable {
        case start = "Start Here"
        case gmrs = "GMRS & FRS"
        case repeaters = "Repeaters & Codes"
        case weather = "Weather & Emergency"
        case radios = "Radios & Cables"
        case backups = "Safety & Backups"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .start: "flag"
            case .gmrs: "antenna.radiowaves.left.and.right"
            case .repeaters: "dot.radiowaves.left.and.right"
            case .weather: "cloud.bolt.rain"
            case .radios: "cable.connector"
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
                    Text("Zero-jargon guide to everyday GMRS & FRS handhelds — camping, trails, road trips, repeaters, weather, and safe backups.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                ScrollView(.horizontal, showsIndicators: false) {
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
            }
            .padding(20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch topic {
                    case .start: startSection
                    case .gmrs: gmrsSection
                    case .repeaters: repeaterSection
                    case .weather: weatherSection
                    case .radios: radiosSection
                    case .backups: backupsSection
                    }
                }
                .padding(20)
                .frame(maxWidth: 840, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Start Here

    private var startSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("First 2 minutes with MacGMRS", icon: "1.circle") {
                bullet("Plug a genuine **FTDI** USB programming cable firmly into the side port of your handheld and power the radio **ON**.")
                bullet("Click **Read Radio** — MacGMRS automatically saves a SHA-256 **Golden Backup** of your radio before you touch anything.")
                bullet("Pick your channels, give them friendly names (like `CAMP`, `TRAIL 1`, or `KIDS`), and add any local repeater tones.")
                bullet("Click **Write Changes** to see a full before/after preview before anything is written back to your radio.")
                bullet("Once finished, **unplug the cable** — you’re ready to take the radio outside.")
            }
            guideCard("Do I need a license? (Short answer: it’s easy)", icon: "checkmark.seal") {
                bullet("**FRS (store-bought blister-pack walkie-talkies):** **No license required** (max 2 W, fixed antenna, no repeaters). Great for kids and short-range camp chatter.")
                bullet("**GMRS:** One simple FCC fee covers **your entire immediate family for 10 years — NO exam and NO Morse code!** It unlocks higher power (up to 5 W handheld / 50 W vehicle), removable antennas, and hilltop repeaters.")
                bullet("**How to get a GMRS license:** Register an FRN at the FCC’s **ULS** website, apply for **GMRS (ZA)**, and pay the fee. You’ll get a callsign (e.g., `WRXX123`) by email — usually in 1–2 business days.")
                bullet("**The one rule to remember:** Say your GMRS callsign every **15 minutes** and when you wrap up a conversation *(e.g., “WRXX123 clear”)*.")
            }
            guideCard("Plain-English Glossary", icon: "book") {
                kvRow("Simplex", "Direct radio-to-radio with no tower in between. Simple and works anywhere.")
                kvRow("Repeater", "A high-power relay radio on a hill or tower that grabs your signal and rebroadcasts it for miles.")
                kvRow("CTCSS / DCS", "Sub-audible tones (often called “privacy codes”) used to filter out strangers’ chatter or ring a repeater’s doorbell.")
                kvRow("Offset (+5 MHz)", "How far apart a repeater’s listen and talk frequencies sit. MacGMRS sets this automatically on `CH 15R–22R`.")
                kvRow("TOT", "Time-Out Timer — cuts off transmit automatically if the button gets mashed inside a backpack.")
            }
        }
    }

    // MARK: - GMRS & FRS

    private var gmrsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Which channel should I use? (FCC Part 95E)", icon: "antenna.radiowaves.left.and.right") {
                kvRow("CH 1–7", "**Everyday shared GMRS/FRS channels.** Up to **5 W** on GMRS handhelds (2 W on FRS). Great for trails, parking lots, and campgrounds.")
                kvRow("CH 8–14", "**Short-range, low-power channels (0.5 W max, narrowband only).** Best around camp or keeping kids talking inside the neighborhood.")
                kvRow("CH 15–22", "**Primary GMRS simplex channels.** Up to **5 W** on handhelds (50 W on vehicle/base radios). Less crowded than CH 1–7.")
                kvRow("CH 15R–22R", "**GMRS repeater channels.** Same frequencies as 15–22, but your radio transmits **+5.000 MHz** higher to reach a hilltop tower.")
                kvRow("NOAA WX", "**Listen-only weather forecasts** (`162.400–162.550 MHz`). Transmit is always locked out so you can’t accidentally broadcast there.")
            }
            guideCard("Real-world range (ignore “36 miles!” on the box)", icon: "ruler") {
                Text("Two-way radios work mostly **line-of-sight** — trees, hills, and buildings block the signal far more than watts do. Realistic distances for a handheld:")
                kvRow("Dense woods / city", "**0.5–1.5 miles** — lots of trees, steel, or brick in the way.")
                kvRow("Suburbs / trails", "**1–3 miles** — depends on terrain and how high you’re standing.")
                kvRow("Open lake / ridge", "**3–10+ miles** — clear sightlines go a surprisingly long way!")
                kvRow("Hilltop repeater", "**20–40+ miles** — because the tower can see over the trees for you.")
                Text("Tip: Moving just **20 feet higher** or stepping out from behind a truck often doubles your range.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            guideCard("Trip & family checklist", icon: "checklist") {
                bullet("**Pick a primary + backup channel** before anyone wanders off (e.g., `CH 16` primary, `CH 4` backup if noisy).")
                bullet("**Agree on a check-in time** (e.g., top of the hour) so you don’t drain batteries staring at silent radios.")
                bullet("**Set Power to Low around camp** — saves battery and keeps you courteous when everyone is within a few hundred yards.")
                bullet("**Test the radios at home first** (and save a backup in MacGMRS) so you’re not guessing in a trailhead parking lot.")
            }
        }
    }

    // MARK: - Repeaters & Codes

    private var repeaterSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("How a GMRS repeater turns 1 mile into 30 miles", icon: "dot.radiowaves.left.and.right") {
                Text("Think of a repeater as a friendly relay station perched high on a hill, mountain, or water tower. Your handheld whispers **up** to the tower on **`467.xxx MHz`** (`+5.000 MHz` shift), and the tower shouts it **back down** across the whole valley on **`462.xxx MHz`** — at the exact same time!")
            }
            guideCard("How to use a repeater — step by step", icon: "figure.walk") {
                bullet("**1. Find a local repeater:** Check **myGMRS.com** (free map) for repeaters near home or your camping destination. Note the **channel** (`15R–22R`), the **TX tone** (e.g., `146.2 Hz` or code `23`), and whether it’s **open** or **permission-required**.")
                bullet("**2. Program it in MacGMRS:** Choose the matching `CH 15R–22R` slot, enter the **TX Tone**, give it a readable name (like `RIDGE RPT`), and leave **RX Tone Off** while testing so you hear every reply.")
                bullet("**3. Write to the radio, unplug, and step outside:** Height and a clear view of the hill help hugely.")
                bullet("**4. Wait half a second after pressing PTT** before you speak so the tower has time to wake up and catch your first word.")
                bullet("**5. Say your callsign + “radio check” or “listening”** — release PTT and listen for a short **courtesy beep** or tail of static confirming the tower heard you!")
                bullet("**6. Pause 2–3 seconds between turns** so anyone else can jump in or call an emergency.")
            }
            guideCard("“Privacy codes” are NOT private!", icon: "lock.open") {
                Text("Every blister-pack radio calls CTCSS/DCS tones **“privacy codes,”** which is wildly misleading:")
                bullet("**Anyone listening with codes turned OFF hears every word.** Never share passwords, gate codes, or anything private on GMRS/FRS.")
                bullet("**What they actually do:** Think of a tone like a **spam filter** (on receive, it keeps your speaker quiet unless someone uses the matching tone) or a **doorbell** (on transmit, it wakes up a repeater).")
                bullet("**Code numbers vs Hz:** Older blister-pack radios use numbers (`1–38` or `1–50`), while programmable radios show the real frequency in Hz (for example, **Code 23 = `146.2 Hz`**). MacGMRS lets you pick the exact Hz value directly.")
            }
            guideCard("Quick troubleshooting (repeater seems silent?)", icon: "wrench.and.screwdriver") {
                kvRow("No courtesy beep", "Double-check you’re on the **`R` (repeater)** channel with **`+5.000 MHz` offset** and the exact **TX Tone**.")
                kvRow("You hit it, hear nothing", "Make sure **RX Tone is Off** while testing (some repeaters don’t send a tone back down).")
                kvRow("Still nothing", "Check whether you’re too low/behind a hill — try stepping outside or onto higher ground.")
            }
            guideCard("Sharing channel lists with friends (CHIRP CSV)", icon: "tablecells") {
                Text("Use **File › Import CHIRP CSV…** and **Export CHIRP CSV…** to swap family, trail, or road-trip channel lists with friends in seconds — even if they use a different radio model.")
            }
        }
    }

    // MARK: - Weather & Emergency

    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("NOAA Weather Radio (built right in)", icon: "cloud.bolt.rain") {
                Text("The US **NOAA Weather Radio** network broadcasts 24/7 local forecasts, storm watches, and emergency alerts on 7 channels between **`162.400` and `162.550 MHz`**.")
                bullet("**Listen-only:** MacGMRS locks transmit OFF on every NOAA channel so you can never accidentally key up on a weather frequency.")
                bullet("**Test which channel comes in clearest** when you arrive at a campsite — usually one or two of the 7 channels will boom in cleanly.")
                bullet("Even when cell service disappears in the mountains, NOAA broadcasts keep working.")
            }
            guideCard("Using GMRS in a real emergency", icon: "exclamationmark.triangle") {
                bullet("**First priority:** If you have cell service or satellite SOS, call **911** directly — **GMRS channels are NOT guaranteed to be monitored 24/7.**")
                bullet("**If radio is all you have:** Try a **local repeater** first (most reach far more ears than simplex), or try **`CH 20`** *(widely used unofficial travel/emergency channel)*.")
                bullet("**Keep the message short and clear:** Say **“Emergency”** → **where you are** (trail marker, milepost, GPS coords) → **what happened** → **how many people / injuries** → **your callsign**, then listen for replies.")
                bullet("If someone else calls an emergency, **stop talking immediately** and help relay the message to someone who can reach 911.")
            }
            guideCard("Battery & backpack tips", icon: "battery.75percent") {
                bullet("**Turn on `TOT` (Time-Out Timer)** so a radio pressed inside a full backpack won’t stay stuck transmitting, kill your battery, and block the whole group’s channel.")
                bullet("**Use the keypad lock** whenever the radio goes in a pocket or pack.")
                bullet("**Pack a spare USB-C cable & power bank** — cold weather drains handheld batteries much faster.")
            }
        }
    }

    // MARK: - Radios & Cables

    private var radiosSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Picking the right programming cable", icon: "cable.connector") {
                bullet("Most programmable GMRS handhelds use a **Kenwood 2-pin (K1)** side connector. **Buy a genuine FTDI chip cable** — cheap knockoff Prolific chips often fail or disconnect on macOS.")
                bullet("Push the plug **all the way in** until it seats snugly (half-inserted plugs cause silent “read failed” errors), and turn the radio **ON** before clicking **Read Radio**.")
                bullet("Some newer GMRS handhelds (like Tidradio TD-H3/H8) have a built-in USB-C port right on the radio — no separate adapter cable needed.")
            }
            guideCard("Verified Live vs Untested (PRs Welcome)", icon: "checkmark.seal") {
                kvRow("TH-UV88-compat.", "**Verified Live** — `57600 8N1`, FTDI K1 USB-C cable, 0-diff round-trip read/write.")
                kvRow("Baofeng UV-5G/GM-15", "**Planned · Untested** *(PRs welcome)* — `9600 8N1`, K1 cable.")
                kvRow("Retevis RB27/HA1G/NR30", "**Planned · Untested** *(PRs welcome)* — K1 / vendor USB.")
                kvRow("Wouxun KG-935G/UV9G", "**Planned · Untested** *(PRs welcome)* — FTDI K1 cable.")
                kvRow("Tidradio TD-H3/H8 GMRS", "**Planned · Untested** *(PRs welcome)* — direct USB-C serial.")
                Text("Only radios marked **Verified Live** have been tested on physical hardware. Have another GMRS or FRS handheld? Open a PR with a driver module or capture!")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Safety & Backups

    private var backupsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            guideCard("Golden Backups (your undo button)", icon: "clock.arrow.circlepath") {
                bullet("MacGMRS automatically saves a **SHA-256 verified backup** before every live read and every write so you can always restore a radio to exactly how it started.")
                bullet("Every write goes through a **before/after diff confirmation** so there are zero surprise changes — and factory calibration regions are left untouched.")
                bullet("**Tip:** Label your first backup right away (e.g., *“Factory original”*) before rearranging channels.")
            }
            guideCard("Built-in FCC Part 95E guardrails", icon: "shield.checkered") {
                bullet("**Low-power check:** Warns if a `CH 8–14` channel is set above `0.5 W` or wideband.")
                bullet("**Repeater offset check:** Flags missing **`+5.000 MHz`** input offsets on `CH 15R–22R`.")
                bullet("**NOAA lockout:** Prevents accidental transmit on weather channels (`162.400–162.550 MHz`).")
                bullet("**A/B display quirk:** Some GMRS handhelds wake up on **band B** after programming — set both A and B to your favorite channel if you want it there on power-up.")
            }
            guideCard("Quick GMRS etiquette", icon: "hand.thumbsup") {
                bullet("**Listen before you talk** so you don’t step on an active conversation.")
                bullet("**ID every 15 minutes** and at the end of your conversation with your GMRS callsign.")
                bullet("Keep channels family-friendly — no music, no broadcasting ads, and no profanity.")
            }
        }
    }

    // MARK: - Components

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
                .frame(width: 155, alignment: .leading)
            Text(LocalizedStringKey(value))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
