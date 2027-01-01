# MacGMRS Field Guide

A plain-English starter guide for everyday **GMRS & FRS handheld radios** on macOS — family camping, trails, road trips, and neighborhood readiness without the jargon.

## 1. Do I Need a License?

- **FRS:** No license required (max 2 W, fixed antenna).
- **GMRS:** One FCC fee covers your **whole immediate family for 10 years — no exam**. Unlocks higher power, removable antennas, and repeaters.
- Identify with your GMRS callsign every **15 minutes** and at the end of a conversation.

## 2. Which Channel Should I Use? (Part 95E)

- **CH 1–7:** Everyday shared GMRS/FRS simplex (up to 5 W on GMRS).
- **CH 8–14:** Short-range low power (**0.5 W max**, narrowband only) — ideal around camp.
- **CH 15–22:** Primary GMRS simplex (up to 5 W handheld, 50 W mobile/base).
- **CH 15R–22R:** GMRS **repeater** pairs (RX `462.xxx`, TX **`+5.000 MHz`** on `467.xxx`).
- **NOAA WX:** Listen-only weather broadcasts (`162.400–162.550 MHz`). TX is locked out.

## 3. Repeaters & “Privacy Codes”

- **Privacy codes are NOT private** — anyone listening with codes turned off hears everything.
- Repeaters use a **CTCSS tone** (e.g., code **23** = **`146.2 Hz`**) as a doorbell tone to open the repeater.
- When testing, leave **RX Tone Off** so you hear all replies, and verify **TX Tone** matches the repeater.
- Use **File › Import/Export CHIRP CSV…** to share trail or family lists with friends.

## 4. Safety & Golden Backups

- Every live read and every write automatically saves a SHA-256 verified backup.
- Built-in **Part 95E checks** flag invalid power, bandwidth, offset, and NOAA transmit mistakes before you write.
