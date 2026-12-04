#!/bin/sh
# build ff800x600 with Ubuntu's binutils-m68k-linux-gnu (no Amiga toolchain needed)
set -e
cd "$(dirname "$0")"
m68k-linux-gnu-as -M -m68000 -o ff800x600.o ff800x600.s
python3 elf2hunk.py ff800x600.o code ff800x600
rm -f ff800x600.o
