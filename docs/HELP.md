# MacGMRS Field Guide

Zero-jargon starter guide for everyday **GMRS & FRS handheld radios** on macOS — camping, trails, road trips, repeaters, weather, and safe backups.

---

## 1. Start Here

- **First 2 minutes:** Plug a genuine **FTDI** USB cable firmly into the radio, power it **ON**, click **Read Radio** (saves a SHA-256 Golden Backup automatically), edit your channels, click **Write Changes** to preview every change, then **unplug and go outside**.
- **Do I need a license?**
  - **FRS** (blister-pack walkie-talkies): **No license needed** (max 2 W, fixed antenna, no repeaters).
  - **GMRS:** One FCC fee covers **your whole immediate family for 10 years — NO exam!** Register at the FCC **ULS** site, apply for **GMRS (ZA)**, and get a callsign (e.g., `WRXX123`).
  - Say your GMRS callsign every **15 minutes** and when wrapping up a conversation.

---

## 2. GMRS & FRS Channels (FCC Part 95E)

| Channels | Power / Mode | Best For |
|---|---|---|
| **CH 1–7** | Up to 5 W GMRS / 2 W FRS | Everyday shared camping, trail, and parking-lot use |
| **CH 8–14** | **0.5 W max**, narrowband only | Short-range camp / neighborhood chatter |
| **CH 15–22** | Up to 5 W handheld (50 W mobile) | Primary GMRS simplex (less crowded than 1–7) |
| **CH 15R–22R** | RX `462.xxx` / TX **`+5.000 MHz`** | GMRS **repeaters** (talk across town or a valley) |
| **NOAA WX** | `162.400–162.550 MHz` | **Listen-only** weather forecasts (TX locked out) |

### Realistic Range (Ignore “36 Miles!” on the Box)
- **Dense woods / city:** ~0.5–1.5 miles
- **Suburbs / trails:** ~1–3 miles
- **Open lake / ridge:** ~3–10+ miles
- **Hilltop repeater:** ~20–40+ miles
- Stepping 20 ft higher or out from behind a truck often doubles range.

---

## 3. Repeaters & “Privacy Codes”

A repeater sits high on a hill or tower: it listens on **`467.xxx MHz`** (`+5.000 MHz` offset) and rebroadcasts loudly on **`462.xxx MHz`**.

### Using a Repeater (Step by Step)
1. Look up a nearby repeater on **myGMRS.com** (note the `15R–22R` channel, **TX Tone**, and whether permission is needed).
2. Enter the matching `CH 15R–22R` slot and **TX Tone** in MacGMRS; leave **RX Tone Off** while testing.
3. Write to the radio, unplug, and step outside.
4. Wait half a second after pressing PTT before speaking, then give your **callsign + “radio check”** or **“listening.”**
5. Listen for a short **courtesy beep** confirming the tower heard you. Pause **2–3 s** between turns.

### “Privacy Codes” Are NOT Private
- Anyone listening with codes turned **OFF** hears every word.
- **CTCSS / DCS tones** act like a spam filter on receive and a doorbell on transmit.
- Blister-pack code numbers map to Hz (e.g., **Code 23 = `146.2 Hz`**).
- Share lists with friends using **File › Import / Export CHIRP CSV…**

---

## 4. Weather & Emergencies

- **NOAA Weather Radio:** 7 listen-only channels (`162.400–162.550 MHz`) — test which comes in clearest at your campsite.
- **Emergencies:** Call **911** first if you have cell/SOS service (GMRS isn't guaranteed monitored 24/7). If radio is all you have, try a local repeater or **`CH 20`**, state **“Emergency” → location → what happened → injuries → callsign**.
- **Pack tips:** Enable **`TOT` (Time-Out Timer)** and keypad lock so a mashed button in a pack doesn't drain your battery or jam the channel.

---

## 5. Radios, Cables & Safety

- **Verified Live:** `TH-UV88`-compatible GMRS handhelds (`57600 8N1`, genuine **FTDI** K1 USB-C cable, 0-diff round-trip).
- **Planned / Untested *(PRs welcome)*:** Baofeng `UV-5G` / `GM-15` / `GM-5R`, Retevis `RB27` / `HA1G` / `NR30`, Wouxun `KG-935G` / `KG-UV9G`, Tidradio `TD-H3` / `TD-H8` (GMRS).
- **Golden Backups:** SHA-256 verified snapshot before every read and write, diff-and-confirm writes, and calibration regions left untouched.
- **Built-in Part 95E guardrails:** Flags >0.5 W or wideband on `CH 8–14`, missing `+5.000 MHz` repeater offsets, and TX on NOAA WX.
- **A/B display quirk:** Some GMRS radios wake up on **band B** after programming — set both A and B to your favorite channel.
