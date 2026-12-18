#!/bin/bash
# Full chain test of the lite scanout (rtg_video_lite.sv, 8 bit 800x600 only).
set -e
# Verilator front end: "verilator", or "verilator-cli" when installed with pip
cd "$(dirname "$0")"
out=obj_rtg_lite; rm -rf $out
${VERILATOR:-verilator} --binary --timing -Wno-fatal -Wno-lint -Wno-style --Mdir $out \
  -MAKEFLAGS CFG_CXXFLAGS_PCH_I=-include --top-module tb_rtg -DENABLE_RTG \
  ../../misc/sdram.sv sdram_model.sv ../rtg_video_lite.sv tb_rtg_lite.sv > $out.log 2>&1 || { tail -30 $out.log; exit 1; }
$out/Vtb_rtg | grep -E "^TEST|status|^--|TOTAL|mismatch|rror|switch|FAIL"
