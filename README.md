<p align="center"><img src="docs/images/macgmr5x-icon.png" width="128" height="128" alt="MacGMR5X icon: a handheld radio inside a console bezel with amber signal arcs"></p>

# MacGMR5X

Native macOS (SwiftUI) programmer for the **Rugged Radios GMR5-X** (FCC ID `2AWYH-GMR5X`) GMRS
handheld radio, built with the same architecture and safety rules as `MacSDS`.

## Status

- **Verified on real hardware (2026-12-31):**
  - Rugged Radios **GMR5-X** (FCC ID `2AWYH-GMR5X`, firmware `B1.93`, internal ID `UV3X`, EEPROM
    header `UV-88`) speaks the **TYT TH-UV88 protocol at 57600 8N1** (`FE FE EE EF ... FD`) over a
    genuine FTDI `FT231X` Kenwood 2-pin (K1) USB-C cable (`BTECH PC03 USB-C`).
  - Two consecutive full `0x22A0` (8,864-byte) reads matched byte-for-byte with 0 bad checksums,
    decoding all 83 factory channels (`1`–`22` × 3 tones, `RPT 15`–`RPT 22`, `R PISMO`, `RGLAMIS`,
    and `WEATHER1`–`WEATHER7`), 16-character names (`name[6]` + `extra_name[10]`), and active/skip
    bitmaps.
  - **Round-trip write verified on hardware (2026-12-31):** added `CH 100` (`MACGMR5X TEST`,
    `146.5200 MHz`, RX Only, skip), read back and verified every byte, then restored the exact
    golden image (8,863/8,864 bytes identical; only the `A/B` band selector byte `0x1143` changed
    `0x05 → 0x01`, flipping from band A to band B on write-mode exit).
  - Writes patch ONLY changed channel fields, bitmaps, and verified `TH-UV88` settings (`0x1140–0x1142`
    work mode / default CH A & B, `0x116C–0x1176` squelch, VOX, TOT, beeps, display/LED/intro mode,
    scan resume, dual watch, battery save, key lock, and `0x1940–0x195F` boot message lines) on top
    of the last read raw image (NUL-padded 16-char names, leaving `0x1143`, `0x1160–0x116B`, and
    `0x1680..<0x1940` untouched), after saving a SHA-256 verified golden raw backup.
- **Included:**
  - Full 200-channel codeplug model (`GMR5XCodeplug`, `.gmr5x` JSON) with factory-style GMRS preset.
  - FCC Part 95E GMRS band plan, 50-tone CTCSS and 104-code DCS (N/I) tables, and live compliance
    validation (enforcing 0.5 W narrowband on Ch 8–14, listen-only rules outside GMRS).
  - CHIRP CSV import and export.
  - SHA-256 verified golden backup store (`~/Library/Application Support/MacGMR5X/Backups/`).
  - Diff & confirm-before-write sheet (`WriteConfirmSheet`) and built-in simulator for offline work.
  - POSIX serial transport (`IOKit` USB-serial discovery, exclusive `flock` + `TIOCEXCL`, raw termios)
    and `gmr5xprobe` CLI (`ports`, `probe`, `dump`, `decode`, `default-codeplug`, `csv-check`).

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
