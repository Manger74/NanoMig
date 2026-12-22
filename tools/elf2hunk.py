#!/usr/bin/env python3
# elf2hunk.py - turn a single-section m68k ELF object (GNU as -M) into an
# AmigaDOS executable: one HUNK_CODE plus HUNK_RELOC32 for R_68K_32 relocs
# against that section. usage: elf2hunk.py in.o section out
import struct, subprocess, sys, re

obj, sec, out = sys.argv[1:4]
subprocess.run(["m68k-linux-gnu-objcopy", "-O", "binary", "-j", sec,
                "--set-section-flags", sec + "=alloc,load,contents", obj, out], check=True)
code = bytearray(open(out, "rb").read())
relocs = []
for line in subprocess.run(["m68k-linux-gnu-objdump", "-r", "-j", sec, obj],
                           capture_output=True, text=True, check=True).stdout.splitlines():
    m = re.match(r"([0-9a-f]{8})\s+(\S+)\s+(\S+)", line)
    if not m or m.group(2) == "TYPE":
        continue
    off, typ, val = int(m.group(1), 16), m.group(2), m.group(3)
    vm = re.fullmatch(re.escape(sec) + r"(?:\+0x([0-9a-f]+))?", val)
    if typ != "R_68K_32" or not vm:
        sys.exit(f"unsupported reloc {typ} {val} at {off:#x}")
    struct.pack_into(">I", code, off, int(vm.group(1) or "0", 16))
    relocs.append(off)

code += bytes(-len(code) % 4)
n = len(code) // 4
h = struct.pack(">6I", 0x3F3, 0, 1, 0, 0, n)
h += struct.pack(">2I", 0x3E9, n) + code
if relocs:
    h += struct.pack(">3I", 0x3EC, len(relocs), 0) + struct.pack(f">{len(relocs)}I", *sorted(relocs)) + struct.pack(">I", 0)
h += struct.pack(">I", 0x3F2)
open(out, "wb").write(h)
print(f"{out}: {len(code)} bytes code, {len(relocs)} relocs")
