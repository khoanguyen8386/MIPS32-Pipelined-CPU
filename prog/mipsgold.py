#!/usr/bin/env python3
"""mipsgold.py - MIPS assembler, instruction-set simulator and pipeline timing
   model for the Harris & Harris pipelined MIPS (add sub and or slt lw sw beq
   addi j; with --ext also bne ori).

   usage: python3 mipsgold.py prog.asm [outdir] [--ext]
   output: prog.hex     machine code ($readmemh)
           expected.tv  expected events "type_cycle_a_b" (hex)
                        type 1 = register write (register, value)
                        type 2 = store (address, data)
           regs.tv      final register values (X = never written)
           trace.txt    listing with the Writeback cycle of each instruction
           summary.txt  instructions, cycles, stalls, flushes, CPI
"""
import sys, os, re

NAMES = "zero at v0 v1 a0 a1 a2 a3 t0 t1 t2 t3 t4 t5 t6 t7 s0 s1 s2 s3 s4 s5 s6 s7 t8 t9 k0 k1 gp sp fp ra".split()
REG = {f"${i}": i for i in range(32)}
REG.update({f"${n}": i for i, n in enumerate(NAMES)})
RT = {"add": 0x20, "sub": 0x22, "and": 0x24, "or": 0x25, "slt": 0x2A}
M32 = 0xFFFFFFFF

def reg(s):
    s = s.strip()
    if s not in REG: raise SyntaxError(f"unknown register '{s}'")
    return REG[s]

def sx(v, b): return v - (1 << b) if (v >> (b - 1)) & 1 else v

def imm16(v, signed=True):
    if signed and not -32768 <= v <= 32767: raise ValueError(f"immediate {v} out of range")
    if not signed and not 0 <= v <= 0xFFFF: raise ValueError(f"immediate {v} out of range")
    return v & 0xFFFF

def parse(src):
    lines, labels, pc = [], {}, 0
    for raw in src.splitlines():
        t = raw.split("#")[0].strip()
        while ":" in t:
            lab, t = t.split(":", 1); labels[lab.strip()] = pc; t = t.strip()
        if not t: continue
        m = t.split(None, 1); op = m[0].lower()
        a = [x.strip() for x in m[1].split(",")] if len(m) > 1 else []
        if op == "nop": op, a = "sll0", []
        elif op == "move": op, a = "add", [a[0], a[1], "$0"]
        elif op == "li": op, a = "addi", [a[0], "$0", a[1]]
        elif op == "b": op, a = "beq", ["$0", "$0", a[0]]
        lines.append((pc, op, a, raw.strip())); pc += 4
    return lines, labels

def encode(pc, op, a, labels, ext):
    if op == "sll0": return 0
    if op in RT:
        return reg(a[1]) << 21 | reg(a[2]) << 16 | reg(a[0]) << 11 | RT[op]
    if op == "addi":
        return 0x08 << 26 | reg(a[1]) << 21 | reg(a[0]) << 16 | imm16(int(a[2], 0))
    if op == "ori":
        if not ext: raise SyntaxError("ori needs --ext")
        return 0x0D << 26 | reg(a[1]) << 21 | reg(a[0]) << 16 | imm16(int(a[2], 0), False)
    if op in ("lw", "sw"):
        mm = re.match(r"(.*)\((.*)\)", a[1]); off = int(mm.group(1) or "0", 0)
        return (0x23 if op == "lw" else 0x2B) << 26 | reg(mm.group(2)) << 21 | reg(a[0]) << 16 | imm16(off)
    if op in ("beq", "bne"):
        if op == "bne" and not ext: raise SyntaxError("bne needs --ext")
        tgt = labels[a[2]] if a[2] in labels else int(a[2], 0)
        off = (tgt - (pc + 4)) >> 2
        return (0x04 if op == "beq" else 0x05) << 26 | reg(a[0]) << 21 | reg(a[1]) << 16 | imm16(off)
    if op == "j":
        tgt = labels[a[0]] if a[0] in labels else int(a[0], 0)
        return 0x02 << 26 | ((tgt >> 2) & 0x3FFFFFF)
    raise SyntaxError(f"unsupported instruction '{op}'")

def fields(w):
    return dict(op=w >> 26, rs=(w >> 21) & 31, rt=(w >> 16) & 31, rd=(w >> 11) & 31,
                funct=w & 63, imm=w & 0xFFFF, addr=w & 0x3FFFFFF)

def disasm(w):
    f = fields(w); op = f["op"]; s = lambda r: f"${r}"
    if w == 0: return "nop"
    if op == 0:
        n = {0x20: "add", 0x22: "sub", 0x24: "and", 0x25: "or", 0x2A: "slt"}.get(f["funct"], "?")
        return f"{n} {s(f['rd'])},{s(f['rs'])},{s(f['rt'])}"
    if op == 0x08: return f"addi {s(f['rt'])},{s(f['rs'])},{sx(f['imm'], 16)}"
    if op == 0x0D: return f"ori {s(f['rt'])},{s(f['rs'])},{f['imm']}"
    if op == 0x23: return f"lw {s(f['rt'])},{sx(f['imm'], 16)}({s(f['rs'])})"
    if op == 0x2B: return f"sw {s(f['rt'])},{sx(f['imm'], 16)}({s(f['rs'])})"
    if op == 0x04: return f"beq {s(f['rs'])},{s(f['rt'])},{sx(f['imm'], 16):+d}"
    if op == 0x05: return f"bne {s(f['rs'])},{s(f['rt'])},{sx(f['imm'], 16):+d}"
    if op == 0x02: return f"j 0x{f['addr'] << 2:x}"
    return f".word 0x{w:08x}"

def ctrl(w):
    """control information used by the hazard unit for an instruction word
       (an all-zero word is the MIPS nop sll $0,$0,0: R-type writing $0)"""
    f = fields(w); op = f["op"]
    regwrite = op in (0x00, 0x23, 0x08, 0x0D)
    writereg = f["rd"] if op == 0 else f["rt"]
    return dict(regwrite=regwrite, writereg=writereg, memtoreg=(op == 0x23),
                branch=op in (0x04, 0x05), rs=f["rs"], rt=f["rt"])

BUBBLE_E = dict(regwrite=False, writereg=0, memtoreg=False, branch=False, rs=0, rt=0)   # cleared by FlushE

def run(words, maxinstr=20000):
    """ISS + cycle model of the pipeline (Fetch/Decode/Execute/Memory/Writeback)."""
    regs = [0] * 32; written = {0}; mem = {}
    events, trace = [], []
    get = lambda pc: words[pc >> 2] if (pc >> 2) < len(words) else 0
    def rr(r, pc):
        if r not in written: raise RuntimeError(f"pc {pc:#x}: read of uninitialised ${r}")
        return regs[r]
    # --- architectural execution, one instruction at a time -----------------
    def execute(pc, w):
        f = fields(w); op = f["op"]; nxt = pc + 4; wr = st = None; taken = False
        if w == 0: pass
        elif op == 0:
            a, b = rr(f["rs"], pc), rr(f["rt"], pc)
            v = {0x20: a + b, 0x22: a - b, 0x24: a & b, 0x25: a | b,
                 0x2A: int(sx(a, 32) < sx(b, 32))}[f["funct"]]
            wr = (f["rd"], v & M32)
        elif op == 0x08: wr = (f["rt"], (rr(f["rs"], pc) + sx(f["imm"], 16)) & M32)
        elif op == 0x0D: wr = (f["rt"], rr(f["rs"], pc) | f["imm"])
        elif op == 0x23:
            ad = (rr(f["rs"], pc) + sx(f["imm"], 16)) & M32
            if ad & 3 or ad >> 2 >= 64: raise RuntimeError(f"pc {pc:#x}: bad address {ad}")
            if ad >> 2 not in mem: raise RuntimeError(f"pc {pc:#x}: load of uninitialised word {ad}")
            wr = (f["rt"], mem[ad >> 2])
        elif op == 0x2B:
            ad = (rr(f["rs"], pc) + sx(f["imm"], 16)) & M32
            if ad & 3 or ad >> 2 >= 64: raise RuntimeError(f"pc {pc:#x}: bad address {ad}")
            st = (ad, rr(f["rt"], pc)); mem[ad >> 2] = st[1]
        elif op in (0x04, 0x05):
            eq = rr(f["rs"], pc) == rr(f["rt"], pc)
            if eq == (op == 0x04): nxt, taken = (pc + 4 + (sx(f["imm"], 16) << 2)) & M32, True
        elif op == 0x02: nxt, taken = ((pc + 4) & 0xF0000000) | (f["addr"] << 2), True
        else: raise RuntimeError(f"pc {pc:#x}: illegal instruction {w:#010x}")
        return nxt, taken, wr, st
    # --- cycle model ---------------------------------------------------------
    # The instruction in Decode is either an executed instruction (pc) or the
    # slot flushed after a taken branch/jump (an all-zero word).  E and M hold
    # the control information that the hazard unit sees in those stages.
    E = M = BUBBLE_E
    D = ("I", 0)                              # instruction 0 is in Decode in cycle 2
    cycle = 2; k = 0; stalls = flushes = 0; target = 0
    while k < maxinstr:
        kind, dpc = D
        w = get(dpc) if kind == "I" else 0
        c = ctrl(w)
        lwstall = E["memtoreg"] and E["writereg"] in (c["rs"], c["rt"])
        brstall = c["branch"] and ((E["regwrite"] and E["writereg"] in (c["rs"], c["rt"])) or
                                   (M["memtoreg"] and M["writereg"] in (c["rs"], c["rt"])))
        if lwstall or brstall:                # Decode holds, a bubble enters Execute
            stalls += 1; M, E = E, BUBBLE_E; cycle += 1; continue
        M, E = E, c                           # instruction moves to Execute
        if kind == "B":                       # flushed slot: the target follows
            D = ("I", target); cycle += 1; continue
        nxt, taken, wr, st = execute(dpc, w)
        wcycle = cycle + 3                    # Decode in 'cycle' -> Writeback 3 cycles later
        trace.append(dict(pc=dpc, w=w, asm=disasm(w), wcycle=wcycle, taken=taken))
        if wr and wr[0] != 0:
            regs[wr[0]] = wr[1]; written.add(wr[0]); events.append((1, wcycle, wr[0], wr[1]))
        if st: events.append((2, wcycle - 1, st[0], st[1]))   # store in the Memory stage
        k += 1
        if taken and nxt == dpc: break        # halt loop ("done: j done")
        if taken: flushes += 1; target = nxt; D = ("B", 0)
        else:     D = ("I", nxt)
        cycle += 1
    trace_stats = dict(instr=k, cycles=trace[-1]["wcycle"], stalls=stalls, flushes=flushes,
                       cpi=trace[-1]["wcycle"] / k)
    events.sort(key=lambda e: (e[1], e[0]))
    return events, regs, written, trace_stats, trace

def assemble(src, ext=False):
    lines, labels = parse(src); words = []
    for pc, op, a, txt in lines:
        try: words.append(encode(pc, op, a, labels, ext))
        except Exception as e: raise SystemExit(f"line '{txt}': {e}")
    return words, lines

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ext = "--ext" in sys.argv
    out = args[1] if len(args) > 1 else "."
    os.makedirs(out, exist_ok=True)
    words, lines = assemble(open(args[0]).read(), ext)
    open(f"{out}/prog.hex", "w").write("".join(f"{w:08x}\n" for w in words))
    events, regs, written, st, trace = run(words)
    with open(f"{out}/expected.tv", "w") as f:
        for t, c, a, b in events: f.write(f"{t:01X}_{c:08X}_{a:08X}_{b:08X}\n")
    open(f"{out}/regs.tv", "w").write("".join(f"{r:08X}\n" if i in written else "XXXXXXXX\n" for i, r in enumerate(regs)))
    with open(f"{out}/trace.txt", "w") as f:
        prev = None
        for t in trace:
            gap = "" if prev is None else ("" if t["wcycle"] - prev == 1 else f"  (+{t['wcycle'] - prev - 1})")
            f.write(f"{t['pc']:02X}  {t['w']:08x}  {t['asm']:<22} W@{t['wcycle']:<4}{gap}\n"); prev = t["wcycle"]
    s = (f"instructions={st['instr']} cycles={st['cycles']} stalls={st['stalls']} "
         f"flushes={st['flushes']} CPI(incl. fill)={st['cpi']:.3f}\n")
    open(f"{out}/summary.txt", "w").write(s); print(s, end="")

if __name__ == "__main__":
    main()
