"""Знімки реального виводу аналізатора, консолі і HTTP-сервісу."""

import json
import shutil
import subprocess
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FIG = Path(__file__).resolve().parent / "figures"
FONT = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 15)
BG = (28, 28, 30)
FG = (220, 220, 220)
PROMPT = (126, 196, 143)
BAR = (48, 48, 50)


def run(args, cwd=ROOT):
    proc = subprocess.run(args, cwd=cwd, capture_output=True, text=True)
    return proc.stdout + proc.stderr


def terminal(title, text, dest, width_chars=92):
    wrapped = []
    for raw in text.splitlines():
        chunks = textwrap.wrap(raw, width=width_chars, replace_whitespace=False, drop_whitespace=False) or [""]
        wrapped.extend(chunks)
    line_h = 20
    pad_x, pad_top = 18, 46
    width = 18 + width_chars * 9 + 18
    height = pad_top + line_h * len(wrapped) + 16
    image = Image.new("RGB", (width, height), BG)
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, width, 32), fill=BAR)
    for i, color in enumerate(((255, 95, 86), (255, 189, 46), (39, 201, 63))):
        draw.ellipse((14 + i * 18, 10, 26 + i * 18, 22), fill=color)
    draw.text((78, 8), title, fill=(190, 190, 190), font=FONT)
    y = pad_top
    for line in wrapped:
        color = PROMPT if line.startswith("$ ") else FG
        draw.text((pad_x, y), line, fill=color, font=FONT)
        y += line_h
    image.save(dest)
    print(dest, image.size)


def http_block(data_dir):
    server = subprocess.Popen(
        ["dart", "run", "bin/shop_server.dart", data_dir],
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    try:
        import time
        time.sleep(1)
        blocks = []
        calls = [
            (
                "curl -sS -G http://127.0.0.1:8080/items --data-urlencode category=напої",
                ["curl", "-sS", "-G", "http://127.0.0.1:8080/items", "--data-urlencode", "category=напої", "-w", "\n%{http_code}"],
            ),
            (
                "curl -sS http://127.0.0.1:8080/items/NONE",
                ["curl", "-sS", "http://127.0.0.1:8080/items/NONE", "-w", "\n%{http_code}"],
            ),
            (
                "curl -sS -X POST http://127.0.0.1:8080/items -H content-type:application/json -d 'не json'",
                ["curl", "-sS", "-X", "POST", "http://127.0.0.1:8080/items", "-H", "content-type: application/json", "-d", "не json", "-w", "\n%{http_code}"],
            ),
        ]
        for shown, args in calls:
            proc = subprocess.run(args, capture_output=True, text=True)
            body, _, code = proc.stdout.rpartition("\n")
            try:
                body = json.dumps(json.loads(body), ensure_ascii=False, indent=2)
            except json.JSONDecodeError:
                pass
            blocks.append(f"$ {shown}\nHTTP {code.strip()}\n{body}")
        return "\n\n".join(blocks)
    finally:
        server.terminate()
        server.wait(timeout=5)


def main():
    FIG.mkdir(parents=True, exist_ok=True)
    data_dir = str(ROOT / "data" / "shot")
    shutil.rmtree(data_dir, ignore_errors=True)
    try:
        checks = "$ dart analyze\n" + run(["dart", "analyze"]).strip()
        checks += "\n\n$ dart test\n" + run(["dart", "test"]).strip()
        terminal("dart analyze і dart test", checks, FIG / "checks.png", 72)

        shown_file = "data/shot"
        cli = f"$ dart run bin/shop_stock.dart --file {shown_file} import-lines --path data/deliveries.txt\n"
        cli += run([
            "dart", "run", "bin/shop_stock.dart", "--file", data_dir,
            "import-lines", "--path", "data/deliveries.txt",
        ]).strip()
        cli += f"\n\n$ dart run bin/shop_stock.dart --file {shown_file} list --category напої --min-qty 10\n"
        cli += run([
            "dart", "run", "bin/shop_stock.dart", "--file", data_dir,
            "list", "--category", "напої", "--min-qty", "10",
        ]).strip()
        terminal("консоль shop_stock", cli, FIG / "cli.png", 96)

        terminal("HTTP-сервіс shelf", http_block(data_dir), FIG / "http.png", 78)
    finally:
        shutil.rmtree(data_dir, ignore_errors=True)


if __name__ == "__main__":
    main()
