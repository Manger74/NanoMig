set config "amiga"
set board "tang_nano20k_aga_deluxe2"
set xml_enable [list "KICKSWITCH" "IDE" "TG68K" "AGA" "CACHE" "TURBO" "TG68K_020_ONLY" "TG68K_MENU_020" "HDMI" "DRIVE_SOUNDS" "DB9A" "DB9B" "MIDI" "NANOPORT" "FLICKER_FIXER" "TURBO_DATA"]
cd ..
source ./scripts/update_xml.tcl
