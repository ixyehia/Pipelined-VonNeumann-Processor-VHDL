#!/usr/bin/env python3
"""Instruction-level reference model: runs a program and prints the final state.

    python refsim.py program.asm [--in HEX[,HEX...]] [--intr-after N] [--dec]

IN values are used in order, one per IN instruction (the last one repeats).

Use it to know what a test program should leave in R0..R7, SP, flags and OUT.PORT.
"""

import argparse
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "asm"))
from assembler import Assembler, AsmError  # noqa: E402

M32 = 0xFFFFFFFF


def run(mem, in_port=0, intr_after=None, max_steps=100000):
    mem = list(mem)
    ins = list(in_port) if isinstance(in_port, (list, tuple)) else [in_port]
    r = [0] * 8
    z = n = c = 0
    sp = 0xFFF
    pc = mem[0] & 0xFFF
    outs = []
    steps = 0

    def flags():
        return (c << 2) | (n << 1) | z

    def nz(v):
        return int(v == 0), (v >> 31) & 1

    while steps < max_steps:
        if intr_after is not None and steps == intr_after:
            mem[sp] = (flags() << 12) | pc
            sp = (sp - 1) & 0xFFF
            pc = mem[1] & 0xFFF
            intr_after = None

        w = mem[pc]
        op, rd, rs1, rs2 = w >> 27, (w >> 24) & 7, (w >> 21) & 7, (w >> 18) & 7
        w2 = mem[(pc + 1) & 0xFFF]
        a, b = r[rs1], r[rs2]
        nxt = (pc + 1) & 0xFFF
        steps += 1

        if op == 0b00000:
            pass
        elif op == 0b00001:
            pc = nxt
            break
        elif op == 0b00010:
            c = 1
        elif op == 0b00100:
            r[rd] = ~a & M32
            z, n = nz(r[rd])
        elif op == 0b00101:
            s = a + 1
            r[rd] = s & M32
            z, n = nz(r[rd])
            c = s >> 32
        elif op == 0b00110:
            r[rd] = (ins.pop(0) if len(ins) > 1 else ins[0]) & M32
        elif op == 0b00111:
            outs.append(b)
        elif op == 0b01000:
            r[rd] = b
        elif op == 0b01001:
            r[rd], r[rs2] = b, r[rd]
        elif op == 0b01010:
            mem[sp] = b
            sp = (sp - 1) & 0xFFF
        elif op == 0b01011:
            sp = (sp + 1) & 0xFFF
            r[rd] = mem[sp]
        elif op in (0b01100, 0b10000):
            s = a + (b if op == 0b01100 else w2)
            r[rd] = s & M32
            z, n = nz(r[rd])
            c = s >> 32
            if op == 0b10000:
                nxt = (pc + 2) & 0xFFF
        elif op in (0b01101, 0b01111):
            res = (a - b) & M32
            if op == 0b01101:
                r[rd] = res
            z, n = nz(res)
            c = int(a < b)
        elif op == 0b01110:
            r[rd] = a & b
            z, n = nz(r[rd])
        elif op == 0b10001:
            k = w2 & 31
            if k:
                c = (a >> (32 - k)) & 1
                r[rd] = (a << k) & M32
            else:
                c = 0
            z, n = nz(r[rd])
            nxt = (pc + 2) & 0xFFF
        elif op == 0b10010:
            r[rd] = a >> (w2 & 31)
            z, n = nz(r[rd])
            nxt = (pc + 2) & 0xFFF
        elif op == 0b10011:
            r[rd] = w2
            nxt = (pc + 2) & 0xFFF
        elif op == 0b10100:
            r[rd] = mem[(a + w2) & 0xFFF]
            nxt = (pc + 2) & 0xFFF
        elif op == 0b10101:
            mem[(a + w2) & 0xFFF] = b
            nxt = (pc + 2) & 0xFFF
        elif op == 0b10111:
            mem[sp] = (pc + 2) & 0xFFF
            sp = (sp - 1) & 0xFFF
            nxt = w2 & 0xFFF
        elif op in (0b11000, 0b11001, 0b11010, 0b11011):
            nxt = (pc + 2) & 0xFFF
            if op == 0b11011:
                nxt = w2 & 0xFFF
            elif op == 0b11000 and z:
                z, nxt = 0, w2 & 0xFFF
            elif op == 0b11001 and n:
                n, nxt = 0, w2 & 0xFFF
            elif op == 0b11010 and c:
                c, nxt = 0, w2 & 0xFFF
        elif op in (0b11100, 0b11101):
            sp = (sp + 1) & 0xFFF
            nxt = mem[sp] & 0xFFF
            if op == 0b11101:
                f = (mem[sp] >> 12) & 7
                c, n, z = f >> 2, (f >> 1) & 1, f & 1
        elif op == 0b11110:
            mem[sp] = (flags() << 12) | nxt
            sp = (sp - 1) & 0xFFF
            nxt = mem[2 + (w & 1)] & 0xFFF
        else:
            raise RuntimeError(f"undefined opcode {op:05b} at {pc:03X}")
        pc = nxt

    return {"R": r, "PC": pc, "SP": sp, "CCR": flags(), "OUT": outs, "steps": steps, "mem": mem}


def main():
    ap = argparse.ArgumentParser(description="Team 19 reference model")
    ap.add_argument("source")
    ap.add_argument("--in", dest="inp", default="0", help="IN.PORT values in order (hex, comma separated)")
    ap.add_argument("--intr-after", type=int, help="take INTR after this many instructions")
    ap.add_argument("--dec", action="store_true")
    a = ap.parse_args()
    try:
        mem, _ = Assembler(10 if a.dec else 16).assemble(open(a.source).read())
    except AsmError as e:
        sys.exit(f"{a.source}: {e}")
    s = run(mem, [int(v, 16) for v in a.inp.replace(" ", ",").split(",") if v], a.intr_after)
    for i, v in enumerate(s["R"]):
        print(f"R{i} = {v:08X}")
    f = s["CCR"]
    print(f"PC = {s['PC']:03X}  SP = {s['SP']:03X}  C N Z = {f >> 2} {(f >> 1) & 1} {f & 1}")
    print("OUT = " + " ".join(f"{v:08X}" for v in s["OUT"]))
    print(f"{s['steps']} instructions")
    return s


if __name__ == "__main__":
    main()
