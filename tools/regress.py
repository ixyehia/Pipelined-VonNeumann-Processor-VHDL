#!/usr/bin/env python3
"""Regression against the reference model.

    python regress.py prepare   assemble tests/*.asm, write build/tests.tcl + expected
    (ModelSim, from sim/)       vsim -c -do regress.do
    python regress.py check     compare build/results.txt with the expected state

IN.PORT values come from sim/<test>.do (IN_VALUES) when that file exists,
otherwise from directives in the test's comments:
    # @in HEX HEX ...    IN.PORT values, one per IN instruction
    # @intr C1 C2 ...    pulse INTR at these cycles after reset (one run each)
    # @intr_after N      where the reference model takes that interrupt
    # @ignore R1 ...     registers whose value depends on interrupt timing
    # @cycles N          cycle limit (default 3000)
"""

import glob
import json
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(ROOT, "asm"))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from assembler import Assembler, write_mem  # noqa: E402
from refsim import run  # noqa: E402

BUILD = os.path.join(ROOT, "build")


def directives(src, name):
    d = {"in": ["0"], "intr": [], "intr_after": None, "ignore": [], "cycles": 3000}
    for m in re.finditer(r"@(\w+)\s+([^\n#;]*)", src):
        key, val = m.group(1), m.group(2).split()
        if key == "in":
            d["in"] = val
        elif key == "intr":
            d["intr"] = [int(v) for v in val]
        elif key == "intr_after":
            d["intr_after"] = int(val[0])
        elif key == "ignore":
            d["ignore"] = [v.upper() for v in val]
        elif key == "cycles":
            d["cycles"] = int(val[0])
    do_file = os.path.join(ROOT, "sim", name + ".do")
    if os.path.exists(do_file):
        m = re.search(r"set\s+IN_VALUES\s+\{([^}]*)\}", open(do_file).read())
        if m and m.group(1).split():
            d["in"] = m.group(1).split()
    return d


def collapse(seq):
    out = []
    for v in seq:
        if not out or out[-1] != v:
            out.append(v)
    return out


def prepare():
    os.makedirs(BUILD, exist_ok=True)
    runs, expected = [], {}
    for path in sorted(glob.glob(os.path.join(ROOT, "tests", "*.asm"))):
        name = os.path.splitext(os.path.basename(path))[0]
        src = open(path).read()
        d = directives(src, name)
        mem, _ = Assembler().assemble(src)
        write_mem(mem, os.path.join(BUILD, name + ".mem"))
        s = run(mem, [int(v, 16) for v in d["in"]], d["intr_after"] if d["intr"] else None)
        expected[name] = {
            "R": s["R"], "PC": s["PC"], "SP": s["SP"], "CCR": s["CCR"],
            "OUT": collapse([0] + s["OUT"])[1:], "ignore": d["ignore"],
        }
        for dyn in ("false", "true"):
            for intr in d["intr"] or [-1]:
                ins = " ".join(d["in"])
                runs.append(f"lappend tests [list {name} {dyn} {{{ins}}} {intr} {d['cycles']}]")
    with open(os.path.join(BUILD, "tests.tcl"), "w") as f:
        f.write("set tests {}\n" + "\n".join(runs) + "\n")
    with open(os.path.join(BUILD, "expected.json"), "w") as f:
        json.dump(expected, f, indent=1)
    print(f"{len(expected)} programs, {len(runs)} simulator runs")


def num(text):
    text = text.strip()
    if not text or re.search(r"[^0-9A-Fa-f]", text):
        return None
    return int(text, 16)


def check():
    expected = json.load(open(os.path.join(BUILD, "expected.json")))
    report, fails = [], 0
    for line in open(os.path.join(BUILD, "results.txt")):
        f = line.split()
        if len(f) < 3:
            continue
        name, dyn, intr = f[:3]
        got = dict(kv.split("=", 1) for kv in f[3:] if "=" in kv)
        e = expected[name]
        bad = []
        for i in range(8):
            if f"R{i}" not in e["ignore"] and num(got.get(f"R{i}", "")) != e["R"][i]:
                bad.append(f"R{i}={got.get(f'R{i}')} want {e['R'][i]:08X}")
        if num(got.get("PC", "")) != e["PC"]:
            bad.append(f"PC={got.get('PC')} want {e['PC']:03X}")
        if num(got.get("SP", "")) != e["SP"]:
            bad.append(f"SP={got.get('SP')} want {e['SP']:03X}")
        ccr = got.get("CCR", "")
        if not re.fullmatch(r"[01]{3}", ccr) or int(ccr, 2) != e["CCR"]:
            bad.append(f"CCR={ccr} want {e['CCR']:03b}")
        outs = [num(v) for v in got.get("OUT", "").split(",") if v]
        if outs != e["OUT"]:
            bad.append("OUT=" + got.get("OUT", "") + " want " + ",".join(f"{v:08X}" for v in e["OUT"]))
        tag = f"{name} dyn={dyn}" + (f" intr@{intr}" if intr != "-1" else "")
        fails += bool(bad)
        report.append((f"FAIL {tag}: " + "; ".join(bad)) if bad else f"pass {tag}")
    report.append(f"\n{len(report) - fails}/{len(report)} runs passed")
    text = "\n".join(report)
    with open(os.path.join(BUILD, "regress.txt"), "w") as f:
        f.write(text + "\n")
    print(text)
    return fails == 0


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("prepare", "check"):
        sys.exit(__doc__)
    if sys.argv[1] == "prepare":
        prepare()
    else:
        sys.exit(0 if check() else 1)
