MacGMRS @VERSION@
=================

Native macOS programmer for everyday GMRS and FRS handheld radios (Part 95E)
with built-in channel validation, CHIRP CSV import/export, live radio
settings, and SHA-256 verified golden backups.

Currently verified on live TH-UV88-compatible GMRS handheld hardware
(57600 8N1 over an FTDI FT231X Kenwood 2-pin K1 USB-C cable).


1. Install
----------

Drag MacGMRS.app into your Applications folder.


2. Open it the first time
-------------------------

MacGMRS is not notarized by Apple. Allow it once:

1. Open MacGMRS from Applications. macOS shows "MacGMRS" Not Opened. Click Done.
2. Open System Settings, then Privacy & Security.
3. Under Security, click Open Anyway next to "MacGMRS".
4. Confirm with Touch ID or your password, then click Open Anyway again.

After this, MacGMRS opens normally.


3. Read & program your GMRS radio
---------------------------------

- Connect a genuine FTDI Kenwood 2-pin (K1) USB-C cable firmly into the
  side accessory port (battery USB-C ports are charge-only).
- Power the radio ON, open MacGMRS, and click Read Radio.
- A SHA-256 verified golden backup is saved automatically before every write.
- Use Help > MacGMRS Field Guide (Cmd-?) for a plain-English guide to
  GMRS/FRS channels, repeaters, privacy codes, and Part 95E basics.


4. License
----------

MacGMRS is free software under the GNU General Public License, version 3
or later. See the Licenses folder. Not affiliated with any radio manufacturer.
