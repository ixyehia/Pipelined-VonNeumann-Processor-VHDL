#!/usr/bin/env python3
"""Assembler for the Team 19 CMPS301 processor.

    python assembler.py program.asm [-o out] [--dec] [-l]

Writes out.mem (ModelSim "mem load -format hex") and out.mif (Quartus).
Numbers are hexadecimal unless --dec is given; 0x is accepted, a leading
'-' gives a two's-complement word. Comments start with #, ; or //.
"""

import argparse
import os
import re
import sys

DEPTH = 4096

OPCODES = {
    "NOP": 0b00000, "HLT": 0b00001, "SETC": 0b00010,
    "NOT": 0b00100, "INC": 0b00101, "IN": 0b00110, "OUT": 0b00111,
    "MOV": 0b01000, "SWAP": 0b01001, "PUSH": 0b01010, "POP": 0b01011,
    "ADD": 0b01100, "SUB": 0b01101, "AND": 0b01110, "CMP": 0b01111,
    "IADD": 0b10000, "SHL": 0b10001, "SHR": 0b10010, "LDM": 0b10011,
    "LDD": 0b10100, "STD": 0b10101, "CALL": 0b10111,
    "JZ": 0b11000, "JN": 0b11001, "JC": 0b11010, "JMP": 0b11011,
    "RET": 0b11100, "RTI": 0b11101, "INT": 0b11110,
}

TWO_WORD = {"IADD", "SHL", "SHR", "LDM", "LDD", "STD", "CALL", "JZ", "JN", "JC", "JMP"}


class AsmError(Exception):
    pass


def strip_comment(line):
    for mark in ("//", "#", ";"):
        line = line.split(mark, 1)[0]
    return line.strip()


def reg(tok):
    m = re.fullmatch(r"[Rr]([0-7])", tok)
    if not m:
        raise AsmError(f"expected R0..R7, got '{tok}'")
    return int(m.group(1))


def word1(op, rd=0, rs1=0, rs2=0, low=0):
    return (op << 27) | (rd << 24) | (rs1 << 21) | (rs2 << 18) | low


class Assembler:
    def __init__(self, base=16):
        self.base = base
        self.labels = {}

    def number(self, tok):
        t = tok.strip()
        if t.upper() in self.labels:
            return self.labels[t.upper()]
        neg = t.startswith("-")
        t = t.lstrip("+-")
        try:
            v = int(t, 16) if t.lower().startswith("0x") else int(t, self.base)
        except ValueError:
            raise AsmError(f"bad number or unknown label '{tok}'")
        if v > 0xFFFFFFFF:
            raise AsmError(f"value '{tok}' does not fit in 32 bits")
        return (-v if neg else v) & 0xFFFFFFFF

    @staticmethod
    def split(rest):
        return [t for t in re.split(r"[,\s]+", rest.strip()) if t]

    @staticmethod
    def mem_operand(text):
        m = re.fullmatch(r"(.*?)\(\s*([Rr][0-7])\s*\)", text.strip())
        if not m:
            raise AsmError(f"expected offset(Rn), got '{text}'")
        return (m.group(1).strip() or "0"), reg(m.group(2))

    def parse(self, source):
        """First pass: addresses and labels. Returns (addr, line_no, text)."""
        items, pc = [], 0
        for no, raw in enumerate(source.splitlines(), 1):
            line = strip_comment(raw)
            while True:
                m = re.match(r"([A-Za-z_]\w*)\s*:(.*)", line)
                if not m:
                    break
                name = m.group(1).upper()
                if name in self.labels:
                    raise AsmError(f"line {no}: label '{m.group(1)}' defined twice")
                self.labels[name] = pc
                line = m.group(2).strip()
            if not line:
                continue
            fields = line.split(None, 1)
            head = fields[0].upper()
            if head == ".ORG":
                try:
                    pc = self.number(fields[1])
                except (IndexError, AsmError):
                    raise AsmError(f"line {no}: bad .ORG")
                if pc >= DEPTH:
                    raise AsmError(f"line {no}: .ORG {pc:X} is outside memory")
                continue
            items.append((pc, no, line))
            pc += 2 if head in TWO_WORD else 1
            if pc > DEPTH:
                raise AsmError(f"line {no}: past the end of memory")
        return items

    def encode(self, line):
        parts = line.split(None, 1)
        mnem, rest = parts[0].upper(), (parts[1] if len(parts) > 1 else "")
        if mnem not in OPCODES:
            args = self.split(line)
            if len(args) != 1:
                raise AsmError(f"unknown instruction '{parts[0]}'")
            return [self.number(args[0])]

        op = OPCODES[mnem]
        args = self.split(rest)

        def need(n, form):
            if len(args) != n:
                raise AsmError(f"usage: {form}")

        if mnem in ("NOP", "HLT", "SETC", "RET", "RTI"):
            need(0, mnem)
            return [word1(op)]
        if mnem in ("NOT", "INC"):
            need(1, f"{mnem} Rdst")
            r = reg(args[0])
            return [word1(op, rd=r, rs1=r, rs2=r)]
        if mnem in ("IN", "POP"):
            need(1, f"{mnem} Rdst")
            return [word1(op, rd=reg(args[0]))]
        if mnem in ("OUT", "PUSH"):
            need(1, f"{mnem} Rsrc")
            return [word1(op, rs2=reg(args[0]))]
        if mnem == "MOV":
            need(2, "MOV Rdst, Rsrc")
            return [word1(op, rd=reg(args[0]), rs2=reg(args[1]))]
        if mnem == "SWAP":
            need(2, "SWAP Rdst, Rsrc")
            r = reg(args[0])
            return [word1(op, rd=r, rs1=r, rs2=reg(args[1]))]
        if mnem in ("ADD", "SUB", "AND"):
            need(3, f"{mnem} Rdst, Rsrc1, Rsrc2")
            return [word1(op, rd=reg(args[0]), rs1=reg(args[1]), rs2=reg(args[2]))]
        if mnem == "CMP":
            need(2, "CMP Rsrc1, Rsrc2")
            return [word1(op, rs1=reg(args[0]), rs2=reg(args[1]))]
        if mnem == "IADD":
            need(3, "IADD Rdst, Rsrc, Imm")
            r = reg(args[1])
            return [word1(op, rd=reg(args[0]), rs1=r, rs2=r), self.number(args[2])]
        if mnem in ("SHL", "SHR"):
            need(2, f"{mnem} Rdst, Imm")
            r, n = reg(args[0]), self.number(args[1])
            if n > 31:
                print(f"warning: {mnem} by {n:X}: only the low 5 bits are used", file=sys.stderr)
            return [word1(op, rd=r, rs1=r, rs2=r), n]
        if mnem == "LDM":
            need(2, "LDM Rdst, Imm")
            return [word1(op, rd=reg(args[0])), self.number(args[1])]
        if mnem in ("LDD", "STD"):
            first, _, second = rest.partition(",")
            if not second:
                raise AsmError(f"usage: {mnem} Rx, offset(Rbase)")
            r = reg(first.strip())
            off, base = self.mem_operand(second)
            if mnem == "LDD":
                return [word1(op, rd=r, rs1=base, rs2=base), self.number(off)]
            return [word1(op, rs1=base, rs2=r), self.number(off)]
        if mnem in ("CALL", "JZ", "JN", "JC", "JMP"):
            need(1, f"{mnem} target")
            return [word1(op), self.number(args[0]) & 0xFFF]
        if mnem == "INT":
            need(1, "INT 0|1")
            idx = self.number(args[0])
            if idx not in (0, 1):
                raise AsmError("INT index must be 0 or 1")
            return [word1(op, low=idx)]
        raise AsmError(f"unhandled '{mnem}'")

    def assemble(self, source):
        mem = [0] * DEPTH
        used = [None] * DEPTH
        listing = []
        for addr, no, line in self.parse(source):
            try:
                words = self.encode(line)
            except AsmError as e:
                raise AsmError(f"line {no}: {e}")
            for i, w in enumerate(words):
                a = addr + i
                if used[a] is not None:
                    raise AsmError(f"line {no}: address {a:03X} already used by line {used[a]}")
                used[a] = no
                mem[a] = w
                listing.append(f"{a:03X}  {w:08X}  {line if i == 0 else ''}")
        return mem, listing


def write_mem(mem, path):
    with open(path, "w") as f:
        f.write("\n".join(f"{w:08X}" for w in mem) + "\n")


def write_mif(mem, path):
    lines = ["WIDTH=32;", f"DEPTH={DEPTH};", "ADDRESS_RADIX=HEX;", "DATA_RADIX=HEX;", "CONTENT BEGIN"]
    a = 0
    while a < DEPTH:
        b = a
        while b + 1 < DEPTH and mem[b + 1] == mem[a]:
            b += 1
        key = f"{a:03X}" if a == b else f"[{a:03X}..{b:03X}]"
        lines.append(f"\t{key} : {mem[a]:08X};")
        a = b + 1
    lines.append("END;")
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser(description="Team 19 assembler")
    ap.add_argument("source")
    ap.add_argument("-o", "--out", help="output path without extension")
    ap.add_argument("--dec", action="store_true", help="numbers without 0x are decimal")
    ap.add_argument("-l", "--list", action="store_true", help="print the listing")
    args = ap.parse_args()

    with open(args.source) as f:
        src = f.read()
    try:
        mem, listing = Assembler(10 if args.dec else 16).assemble(src)
    except AsmError as e:
        sys.exit(f"{args.source}: {e}")

    out = args.out or os.path.splitext(args.source)[0]
    write_mem(mem, out + ".mem")
    write_mif(mem, out + ".mif")
    if args.list:
        print("\n".join(listing))
    print(f"{args.source}: {len(listing)} words -> {out}.mem, {out}.mif")


if __name__ == "__main__":
    main()
