#!/usr/bin/env python3
"""Знімки запусків лабораторної роботи 3."""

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
    tests = "$ dart test --reporter expanded\n" + run(["dart", "test", "--reporter", "expanded"])
    output = "$ dart run bin/shop_stock.dart\n" + run(["dart", "run", "bin/shop_stock.dart"])
    terminal("lab3 analyze", analyze, FIG / "analyze.png")
    terminal("lab3 test", tests, FIG / "test.png")
    terminal("lab3 run", output, FIG / "run.png", width_chars=88)
    (HERE / "analyze.txt").write_text(analyze, encoding="utf-8")
    (HERE / "test.txt").write_text(tests, encoding="utf-8")
    (HERE / "run.txt").write_text(output, encoding="utf-8")


if __name__ == "__main__":
    main()
