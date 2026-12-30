set config "amiga"
set board "tang_nano20k_ff"
set xml_enable [list "FX68K" "KICKSWITCH" "IDE" "HDMI" "DRIVE_SOUNDS" "DB9A" "DB9B" "MIDI" "FLICKER_FIXER" "SUPERPAL"]
cd ..
source ./scripts/update_xml.tcl
