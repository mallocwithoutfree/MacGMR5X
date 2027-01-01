# MacGMR5X Field Guide

A plain-English starter guide for the **Rugged Radios GMR5-X** (`2AWYH-GMR5X`, `TYT TH-UV88` clone protocol @ `57600 8N1`).

## 1. Getting Started

1. Seat your FTDI Kenwood 2-pin (K1) USB-C cable firmly into the GMR5-X side port.
2. Turn the radio **ON** and click **Read Radio** — MacGMR5X saves a SHA-256 **Golden Backup** automatically.
3. Edit channels, names, tones, or live settings (`0x1140–0x1142`, `0x116C–0x1176`, boot message strings).
4. Click **Write Changes** → inspect the diff → **Back Up & Write**.

> **B1.93 quirk:** On write exit, firmware `B1.93` resets the active band pointer (`0x1143`) back to **band B** (`mrBch`). Set both A and B channel selectors to your preferred channel if you want it to wake up there.

## 2. GMRS vs FRS (Part 95E)

- **CH 1–7:** Shared GMRS/FRS simplex (`462 MHz`, up to 5 W GMRS).
- **CH 8–14:** Shared low-power (`467 MHz`, **0.5 W max / 12.5 kHz narrowband**).
- **CH 15–22:** GMRS primary simplex (`462 MHz`).
- **CH 15R–22R:** GMRS **repeater** pairs (RX `462.xxx`, TX **`+5.000 MHz`** on `467.xxx`).
- **NOAA WX:** Receive-only (`162.400–162.550 MHz`). TX is locked out.
- **License & ID:** US GMRS requires an FCC GMRS license (covers your immediate family for 10 years). ID every 15 minutes and at the end of a conversation.

## 3. Repeaters & CTCSS/DCS “Privacy Codes”

- Privacy codes are **not private** — anyone with tone off hears everything.
- Repeaters use **CTCSS** (e.g., code **23** = **`146.2 Hz`**) as a doorbell tone to open the repeater.
- When troubleshooting, leave **RX Tone Off** so you hear all traffic; verify **TX Tone** matches the repeater's input tone.
- Use **File › Import/Export CHIRP CSV…** to share channel lists cleanly.

## 4. Backups & Firmware

- Golden raw backups live in `~/Library/Application Support/MacGMR5X/Backups/`.
- Rugged Radios does **not** publish user-flashable GMR5-X firmware, so MacGMR5X intentionally has no firmware flasher.
