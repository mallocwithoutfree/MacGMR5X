MacGMR5X @VERSION@
=================

Native macOS programmer for the Rugged Radios GMR5-X (FCC ID 2AWYH-GMR5X)
GMRS handheld radio. Verified on firmware B1.93 (TYT TH-UV88 protocol,
internal ID UV3X, 57600 8N1) over an FTDI FT231X Kenwood 2-pin (K1)
USB-C programming cable (such as the BTECH PC03 USB-C).


1. Install
----------

Drag MacGMR5X.app into your Applications folder.


2. Open it the first time
-------------------------

MacGMR5X is not notarized by Apple. Thus macOS stops it the first time you
open it. You must allow it one time:

1. Open MacGMR5X from Applications. macOS shows "MacGMR5X" Not Opened. Click Done. (Do not click Move to Trash.)
2. Open System Settings, then Privacy & Security.
3. Scroll down to Security. Find the line "MacGMR5X" was blocked to protect your Mac. Click Open Anyway.
4. Enter your Mac password (or use Touch ID) when macOS asks.
5. macOS asks again. Click Open Anyway.

The Open Anyway button stays for about one hour after step 1. If you do not
see it, do step 1 again.

After this, MacGMR5X opens normally.


3. Read & program your GMR5-X
-----------------------------

- Connect a genuine FTDI Kenwood 2-pin (K1) USB-C cable firmly into the
  side accessory port (past the waterproof flap). The USB-C port on the
  battery pack is charge-only.
- Power the GMR5-X ON.
- Open MacGMR5X and click Read Radio. A SHA-256 verified raw 8,864-byte
  golden backup is saved automatically in:
      ~/Library/Application Support/MacGMR5X/Backups
- Edit channels (200 slots, 16-character names, 50 CTCSS tones, 104 DCS
  codes, Part 95E validation) or import/export CHIRP CSV files.
- Click Write Changes to inspect the exact diff. MacGMR5X saves a fresh
  verified raw backup before every write and skips the protected range
  0x1680-0x1940.


4. Command-line tool (gmr5xprobe)
---------------------------------

The folder Command Line Tools holds gmr5xprobe:
  ports, probe, dump, decode, default-codeplug, csv-check.

To install it, open Terminal and run:

  sudo mkdir -p /usr/local/bin
  sudo cp "/Volumes/MacGMR5X @VERSION@/Command Line Tools/gmr5xprobe" /usr/local/bin/
  sudo xattr -d com.apple.quarantine /usr/local/bin/gmr5xprobe


5. License
----------

MacGMR5X is free software under the GNU General Public License, version 3
or later. See the folder Licenses. gmr5xprobe uses Apple's
swift-argument-parser (Apache 2.0).

Not affiliated with Rugged Radios.
