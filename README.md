<p align="center"><img src="docs/images/macgmr5x-icon.png" width="128" height="128" alt="MacGMR5X icon: a handheld radio inside a console bezel with amber signal arcs"></p>

# MacGMR5X

Native macOS (SwiftUI) programmer for the **Rugged Radios GMR5-X** (FCC ID `2AWYH-GMR5X`) GMRS
handheld radio, built with the same architecture and safety rules as `MacSDS`.

## Status

- **Ready today (offline + simulator):**
  - Full 200-channel codeplug model (`GMR5XCodeplug`, `.gmr5x` JSON) with a factory-style GMRS preset
    (22 GMRS channels, 8 repeater channels RP15–RP22, 10 NOAA weather channels).
  - FCC Part 95E GMRS band plan, 50-tone CTCSS and 104-code DCS (N/I) tables, and live compliance
    validation (e.g. enforcing 0.5 W narrowband on Ch 8–14, listen-only rules outside GMRS).
  - CHIRP CSV import and export.
  - SHA-256 verified golden backup store (`~/Library/Application Support/MacGMR5X/Backups/`).
  - Diff & confirm-before-write sheet (`WriteConfirmSheet`) and simulated radio protocol.
  - POSIX serial transport (`IOKit` USB-serial discovery, exclusive `flock` + `TIOCEXCL`, raw termios)
    and read-only multi-baud protocol prober with JSONL transcript capture (`gmr5xprobe`).
- **Waiting on the USB-C K1 programming cable:**
  - Live wire protocol capture and exact EEPROM memory map for the GMR5-X. Live hardware writes
    stay gated until the real driver is implemented and verified against a golden raw backup.

## Build & test

```sh
swift build
swift test
cd App && xcodegen generate
xcodebuild -project App/MacGMR5X.xcodeproj -scheme MacGMR5X -configuration Release build
```

## CLI (`gmr5xprobe`)

```sh
swift run gmr5xprobe ports
swift run gmr5xprobe probe /dev/cu.usbserial-... --log probe.jsonl
swift run gmr5xprobe default-codeplug factory.gmr5x
swift run gmr5xprobe csv-check channels.csv
```

## License

GPL-3.0-or-later. Not affiliated with Rugged Radios.
