# MiSTle Dummy Core

Minimaler Core für den Tang Nano 20K (HDMI), abgeleitet von
[NanoMig](https://github.com/Manger74/NanoMig). Er zeigt nur das Bild
`src/MiSTle_Dummy.png`. Vom Amiga ist nichts mehr enthalten.

## Was noch drin ist

- FPGA Companion: extern oder der BL616 auf dem Board, Umschaltung wie bei NanoMig
- OSD-Menü: **F12** oder Taste S1, per Tastatur, Gamepad oder DB9-Joystick an Port 1
- Companion-Menü mit Core-Loading: **Shift+F12** (USB-Tastatur nötig)
- SD-Karte für den Companion (Dateiauswahl, FTP)
- HDMI mit dem PAL-Timing von NanoMig (720x576, 28,5 MHz), Ton stumm
- WS2812-Status-LED

SDRAM und Flash werden nicht benutzt, es ist kein Kickstart nötig.

## Bauen

- Kommandozeile: `gw_sh build.tcl`
- IDE: `dummy_tang_nano20k.gprj` öffnen

Das Ergebnis liegt in `impl/pnr/dummy_tang_nano20k.fs` und `.bin`.

**"Use JTAG as regular IO" muss aus bleiben** (ist so voreingestellt), sonst
kann der Companion keinen anderen Core mehr laden.

## Bild oder Menü ändern

`src/MiSTle_Dummy.png` (768x576, einfarbiger Hintergrund) oder `src/dummy.xml`
ändern und danach `python3 tools/gen_hex.py` aufrufen (braucht Pillow und numpy).
Links und rechts werden je 24 Pixel Hintergrund abgeschnitten.
Gespeichert werden nur zwei Ausschnitte: alles über Zeile 330 (Symbol) und alles
darunter (Schrift), zusammen höchstens 65536 Pixel und 256 Farben.

## Dateien

Neu oder gekürzt: `top.sv`, `logo.v`, `sysctrl.v`, `hid.v`, `dummy.*`.
Alle anderen Verilog-Dateien sind unverändert aus NanoMig (Commit 30eab34).
