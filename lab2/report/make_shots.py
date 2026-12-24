#!/usr/bin/env python3
"""Знімки запусків лабораторної роботи 2."""

import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
from terminal_shot import terminal

FIG = HERE / "figures"


def run(args):
    proc = subprocess.run(args, cwd=ROOT, capture_output=True, text=True)
    return (proc.stdout + proc.stderr).rstrip() + "\n"


def main():
    FIG.mkdir(parents=True, exist_ok=True)
    analyze = "$ dart analyze\n" + run(["dart", "analyze"])
    output = "$ dart run bin/shop_stock.dart\n" + run(["dart", "run", "bin/shop_stock.dart"])
    fix = "$ dart fix --dry-run\n" + run(["dart", "fix", "--dry-run"])
    terminal("lab2 analyze", analyze, FIG / "analyze.png")
    terminal("lab2 run", output, FIG / "run.png", width_chars=88)
    terminal("lab2 fix", fix, FIG / "fix.png")
    (HERE / "analyze.txt").write_text(analyze, encoding="utf-8")
    (HERE / "run.txt").write_text(output, encoding="utf-8")
    (HERE / "fix.txt").write_text(fix, encoding="utf-8")


if __name__ == "__main__":
    main()
