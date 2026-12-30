#!/bin/sh
# build the Amiga tools (default ff800x600) with Ubuntu's binutils-m68k-linux-gnu
# usage: ./build_ff800x600.sh [name ...]   e.g. ./build_ff800x600.sh ff800x600 nm800
set -e
cd "$(dirname "$0")"
for n in ${@:-ff800x600}; do
  m68k-linux-gnu-as -M -m68000 -o $n.o $n.s
  python3 elf2hunk.py $n.o code $n
  rm -f $n.o
done
