#!/usr/bin/env python3
"""stage_expect.py - expected per-cycle values for Labs 5, 6 and 7
   (Fetch, Fetch+Decode, Fetch+Decode+Execute without write-back).
   Cycle c: Fetch holds instruction c-1, Decode c-2, Execute c-3 (c = 1, 2, ...).
   usage: python3 stage_expect.py lab5|lab6|lab7 prog.asm outdir"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mipsgold as G
M = 0xFFFFFFFF
PRE = {1: 5, 2: 12, 3: 3, 4: 7, 5: 11, 6: (-10) & M, 7: 0x80}       # preloaded registers
NCYC = 14

def sx(v, b): return v - (1 << b) if (v >> (b - 1)) & 1 else v
def word(words, i): return words[i] if 0 <= i < len(words) else 0
def rd(r): return 0 if r == 0 else PRE.get(r, 0)

def decode_ctl(w):
    """main decoder + ALU decoder (Tables 7.5 and 7.2), zeros for don't-cares"""
    op, fn = w >> 26, w & 63
    t = {0x00: (1, 1, 0, 0, 0, 0, 0, 2), 0x23: (1, 0, 1, 0, 0, 1, 0, 0), 0x2B: (0, 0, 1, 0, 1, 0, 0, 0),
         0x04: (0, 0, 0, 1, 0, 0, 0, 1), 0x08: (1, 0, 1, 0, 0, 0, 0, 0), 0x02: (0, 0, 0, 0, 0, 0, 1, 0)}
    rw, rdst, asrc, br, mw, m2r, j, aluop = t.get(op, (0,) * 8)
    if aluop == 0: ac = 2
    elif aluop == 1: ac = 6
    else: ac = {0x20: 2, 0x22: 6, 0x24: 0, 0x25: 1, 0x2A: 7}.get(fn, 2)
    return dict(RegWrite=rw, RegDst=rdst, ALUSrc=asrc, MemWrite=mw, MemtoReg=m2r, ALUControl=ac)

def alu(a, b, f):
    if f == 0: return a & b
    if f == 1: return a | b
    if f == 2: return (a + b) & M
    if f == 6: return (a - b) & M
    if f == 7: return int(sx(a, 32) < sx(b, 32))
    return 0

def main():
    lab, prog, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    words, _ = G.assemble(open(prog).read())
    open(f"{out}/prog.hex", "w").write("".join(f"{w:08x}\n" for w in words))
    rows = []
    for c in range(1, NCYC + 1):
        if lab == "lab5":
            pc = 4 * (c - 1)
            rows.append((f"{pc:08x}{word(words, c - 1):08x}{pc + 4:08x}",
                         [c, f"{pc:08X}", f"{word(words, c - 1):08X}", G.disasm(word(words, c - 1)), f"{pc + 4:08X}"]))
        elif lab == "lab6":
            w = word(words, c - 2) if c >= 2 else 0
            f = G.fields(w)
            r1, r2, imm = rd(f["rs"]), rd(f["rt"]), sx(f["imm"], 16) & M
            rows.append((f"{w:08x}{r1:08x}{r2:08x}{imm:08x}{f['rs']:02x}{f['rt']:02x}{f['rd']:02x}",
                         [c, f"{w:08X}", G.disasm(w), f["rs"], f["rt"], f["rd"], f"{r1:08X}", f"{r2:08X}", f"{imm:08X}"]))
        else:
            w = word(words, c - 3) if c >= 3 else (0 if c == 2 else None)   # cycle 2: the reset value of the Decode register (nop)
            if w is None:   # Execute register after reset: all zero
                k = dict(RegWrite=0, RegDst=0, ALUSrc=0, MemWrite=0, MemtoReg=0, ALUControl=0); a = b = imm = 0; wreg = 0; dis = "(reset)"
            else:
                f = G.fields(w); k = decode_ctl(w); a, b = rd(f["rs"]), rd(f["rt"]); imm = sx(f["imm"], 16) & M
                wreg = f["rd"] if k["RegDst"] else f["rt"]; dis = G.disasm(w)
            srcb = imm if k["ALUSrc"] else b
            res = alu(a, srcb, k["ALUControl"])
            flags = (k["ALUSrc"] << 4) | (k["RegDst"] << 3) | (k["RegWrite"] << 2) | (k["MemtoReg"] << 1) | k["MemWrite"]
            rows.append((f"{res:08x}{srcb:08x}{wreg:02x}{k['ALUControl']:01x}{flags:02x}",
                         [c, dis, k["ALUControl"], k["ALUSrc"], k["RegDst"], k["RegWrite"], k["MemtoReg"], k["MemWrite"],
                          f"{a:08X}", f"{srcb:08X}", f"{res:08X}", wreg]))
    open(f"{out}/expected.hex", "w").write("".join(r[0] + "\n" for r in rows))
    import json
    json.dump([r[1] for r in rows], open(f"{out}/expected.json", "w"))
    print(f"{lab}: {len(rows)} expected cycles written to {out}")

if __name__ == "__main__":
    main()
