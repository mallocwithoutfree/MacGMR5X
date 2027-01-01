<p align="center"><img src="docs/images/macgmr5x-icon.png" width="128" height="128" alt="MacGMRS icon: a handheld radio inside a console bezel with amber signal arcs"></p>

# MacGMRS

Native macOS (SwiftUI) programmer for everyday **GMRS and FRS** handheld radios (FCC Part 95E) — built for camping, trails, road trips, and family preparedness, with zero jargon and no Windows VM required.

- **Plain-English GMRS/FRS Channel Editor:** 200 channel slots, 16-character names, 50 CTCSS tones, 104 DCS codes, and NOAA weather RX-only channels.
- **Built-In Part 95E Validation:** Automatically flags invalid power/bandwidth on `CH 8–14`, missing `+5.000 MHz` repeater offsets, and accidental TX on NOAA WX.
- **CHIRP CSV Import & Export:** Share channel lists cleanly with friends or other radios.
- **Live Radio Settings & Golden Backups:** SHA-256 verified raw backups before every write, diff-and-confirm writes, and safe protection of factory calibration regions.
- **In-App Field Guide (`⌘?`):** Plain-English walkthrough of licensing, FRS vs GMRS, repeaters, and privacy codes (also in [docs/HELP.md](docs/HELP.md)).

## Supported & Planned GMRS/FRS Hardware

Only models marked **Verified Live** have been tested on physical hardware. All other models are **untested** — **pull requests (PRs)** with driver modules, dumps, or protocol notes are warmly welcome!

| Family / Protocol | Connection | Status |
|---|---|---|
| **`TH-UV88`-compatible GMRS handhelds** | `57600 8N1` · FTDI K1 USB-C cable | **Verified Live** (0-diff round-trip) |
| **Baofeng UV-5G / GM-15 / GM-5R** | `9600 8N1` · K1 USB-C cable | **Planned · Untested** *(PRs welcome)* |
| **Retevis RB27 / HA1G / NR30** | K1 / vendor USB | **Planned · Untested** *(PRs welcome)* |
| **Wouxun KG-935G / KG-UV9G** | FTDI K1 USB cable | **Planned · Untested** *(PRs welcome)* |
| **Tidradio TD-H3 / TD-H8 (GMRS)** | Direct USB-C serial | **Planned · Untested** *(PRs welcome)* |

## Build & Test

```sh
swift test
zsh tools/release/make-dmg.sh
```

## Contributing

Have another GMRS or FRS handheld? Open a **PR** with a driver module, read-only capture, or test notes so we can expand compatibility and mark it verified!

## License

GPL-3.0-or-later. Not affiliated with any radio manufacturer.
