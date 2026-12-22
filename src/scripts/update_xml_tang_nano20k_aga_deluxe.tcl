set config "amiga"
set board "tang_nano20k_aga_deluxe"
set xml_enable [list "KICKSWITCH" "IDE" "TG68K" "AGA" "CACHE" "TURBO" "TG68K_020_ONLY" "HDMI" "DRIVE_SOUNDS" "DB9A" "DB9B" "MIDI" "NANOPORT" "FLICKER_FIXER" "SUPERPAL" "TURBO_DATA"]
cd ..
source ./scripts/update_xml.tcl
