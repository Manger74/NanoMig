#!/bin/bash
# build_rtg_lite.sh - baut den RTG_LITE-Core (rtglite) und minimig_lite.card
# und legt beides zusammen in einem Ordner ab.
#
# Aufruf in WSL:  bash build_rtg_lite.sh
#   REPO  NanoMig-Repo           (Standard: ~/NanoMig)
#   OUT   Zielordner             (Standard: ~/NanoMig_RTG_LITE)
#   GOWIN Gowin-IDE              (Standard: ~/gowin)
#   SRC   Quelle des Branches    (Standard: github.com/Manger74/NanoMig)
#   VASM, NDK_INC, P96_INC       wie fuer src/rtg/amiga/build_card.sh
#   SKIP_CARD=1                  nur den Core bauen (ohne vasm/NDK/P96-Includes)
#
# Dein Checkout bleibt unberuehrt: gebaut wird in einem eigenen git-worktree
# (.wt_rtg_lite im Repo, in .git/info/exclude eingetragen).
set -e
REPO=${REPO:-$HOME/NanoMig}
OUT=${OUT:-$HOME/NanoMig_RTG_LITE}
GOWIN=${GOWIN:-$HOME/gowin}
WT=$REPO/.wt_rtg_lite
SRC=${SRC:-https://github.com/Manger74/NanoMig.git}

if [ -z "$SKIP_CARD" ]; then
  : "${NDK_INC:?NDK_INC setzen (NDK-Assembler-Includes, mit / am Ende) oder SKIP_CARD=1}"
  : "${P96_INC:?P96_INC setzen (Picasso96Develop) oder SKIP_CARD=1}"
  command -v "${VASM:-vasmm68k_mot}" >/dev/null || { echo "vasmm68k_mot nicht gefunden (PATH oder VASM) oder SKIP_CARD=1"; exit 1; }
fi

# --- Quellstand: Branch RTG_LITE in eigenem worktree ---
cd "$REPO"
git fetch "$SRC" RTG_LITE
REV=$(git rev-parse FETCH_HEAD)
if [ -d "$WT" ]; then
  git -C "$WT" checkout -q --detach "$REV"
else
  git worktree add -q --detach "$WT" "$REV"
  grep -qx '.wt_rtg_lite/' .git/info/exclude 2>/dev/null || echo '.wt_rtg_lite/' >> .git/info/exclude
fi
REV=$(git -C "$WT" rev-parse --short HEAD)
echo "== Stand $REV"

# --- Treiber zuerst (schnell, zeigt Assemblerfehler sofort) ---
[ -z "$SKIP_CARD" ] && bash "$WT/src/rtg/amiga/build_card.sh"

# --- Core ---
export PATH=$PATH:$GOWIN/IDE/bin QT_QPA_PLATFORM=minimal
cd "$WT/src"
FS=impl/pnr/nanomig_20_rtglite.fs
rm -f "$FS"                                  # kein alter Bitstream, falls der Build scheitert
gw_sh scripts/build_020_video.tcl rtglite 2>&1 | tee build_rtglite.log
[ -f "$FS" ] || { echo "Bitstream fehlt: $WT/src/$FS"; exit 1; }

# --- gemeinsamer Ordner ---
mkdir -p "$OUT"
cp "$FS"                                 "$OUT/nanomig_20_rtglite.fs"
if [ -z "$SKIP_CARD" ]; then cp rtg/amiga/cards/minimig_lite.card "$OUT/minimig.card"; else echo "Treiber nicht gebaut (SKIP_CARD)"; fi
cp rtg/amiga/minimig.card.asm            "$OUT/minimig_lite.card.asm"
cp build_rtglite.log                     "$OUT/"
for r in impl/pnr/nanomig_20_rtglite.rpt.txt impl/pnr/nanomig_20_rtglite.tr.html impl/pnr/nanomig_20_rtglite_tr_content.html; do
  [ -f "$r" ] && cp "$r" "$OUT/"
done
cat > "$OUT/LIESMICH.txt" <<EOF
NanoMig RTG_LITE (Branch RTG_LITE, Stand $REV)

nanomig_20_rtglite.fs  Core: RTG nur 800x600 in 8 Bit (CLUT)
minimig.card           P96-Treiber (minimig_lite.card) -> LIBS:Picasso96/minimig.card

- VRAM: 512 KB. Tooltype VIDEOMEMORY im Monitor-Icon entfernen oder auf 0 setzen
  (VIDEOMEMORY=1..7 waere wieder 1..7 MB).
- In Picasso96Mode nur 800x600 CLUT anlegen; andere Modi und 16 Bit lehnt der Treiber ab.
- Fast RAM im OSD aktiv lassen (Framebuffer liegt im Fast RAM).
EOF

echo
grep -E "Logic|Register|BSRAM|CLS" impl/pnr/nanomig_20_rtglite.rpt.txt 2>/dev/null | head -8 || true
echo "== fertig: $OUT"
ls -l "$OUT"
