set config "amiga"
set board "tang_nano20k_aga_ff"
set xml_enable [list "KICKSWITCH" "IDE" "TG68K" "AGA" "CACHE" "TURBO" "TG68K_MENU_NO_010" "HDMI" "DRIVE_SOUNDS" "DB9A" "DB9B" "MIDI" "NANOPORT" "RTC" "FLICKER_FIXER" "SUPERPAL" "TURBO_DATA"]
cd ..
source ./scripts/update_xml.tcl
