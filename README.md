<p align="center"><img src="docs/images/macgmr5x-icon.png" width="128" height="128" alt="MacGMRS icon: a handheld radio inside a console bezel with amber signal arcs"></p>

# MacGMRS

Native macOS (SwiftUI) programmer for everyday **GMRS and FRS** handheld radios (FCC Part 95E) — built for camping, trails, road trips, and family preparedness, with zero jargon and no Windows VM required.

- **Plain-English GMRS/FRS Channel Editor:** 200 channel slots, 16-character names, 50 CTCSS tones, 104 DCS codes, and NOAA weather RX-only channels.
- **Built-In Part 95E Validation:** Automatically flags invalid power/bandwidth on `CH 8–14`, missing `+5.000 MHz` repeater offsets, and accidental TX on NOAA WX.
- **CHIRP CSV Import & Export:** Share channel lists cleanly with friends or other radios.
- **Live Radio Settings & Golden Backups:** SHA-256 verified raw backups before every write, diff-and-confirm writes, and safe protection of factory calibration regions.
- **In-App Field Guide (`⌘?`):** Plain-English walkthrough of licensing, FRS vs GMRS, repeaters, and privacy codes (also in [docs/HELP.md](docs/HELP.md)).

## Supported Hardware

- **Verified live:** `TH-UV88`-compatible GMRS handheld protocol (`57600 8N1` over FTDI Kenwood 2-pin K1 USB-C cable), with 0-diff round-trip verification.
- Designed with a clean driver protocol layer to add additional GMRS/FRS handhelds over time.

## Build & Test

```sh
swift test
zsh tools/release/make-dmg.sh
```

## License

GPL-3.0-or-later. Not affiliated with any radio manufacturer.
