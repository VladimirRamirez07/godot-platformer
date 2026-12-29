"""Dibuja en pixel art los props genericos del juego (bandera de meta).

Uso:
    python tools/build_props.py assets/props
Genera pole.png (mastil con esfera) y flag.png (bandera de 2 cuadros que ondea).
Requiere Pillow.
"""
import sys
from pathlib import Path

from PIL import Image

OUTLINE = (28, 22, 40, 255)
POLE = (232, 226, 214, 255)
POLE_SHADE = (170, 162, 150, 255)
BALL = (250, 184, 56, 255)
BALL_LIGHT = (255, 226, 140, 255)
BALL_SHADE = (196, 120, 30, 255)
FLAG = (46, 170, 160, 255)
FLAG_LIGHT = (110, 214, 196, 255)
FLAG_SHADE = (24, 116, 112, 255)
STAR = (255, 244, 214, 255)

POLE_HEIGHT = 144


def build_pole() -> Image.Image:
    img = Image.new("RGBA", (10, POLE_HEIGHT + 10), (0, 0, 0, 0))
    px = img.load()
    # Esfera de 8x8 arriba.
    ball = [
        "..XXXX..",
        ".XLLBBX.",
        "XLLBBBBX",
        "XLBBBBBX",
        "XBBBBBSX",
        "XBBBBSSX",
        ".XBSSSX.",
        "..XXXX..",
    ]
    colors = {"X": OUTLINE, "L": BALL_LIGHT, "B": BALL, "S": BALL_SHADE}
    for y, row in enumerate(ball):
        for x, c in enumerate(row):
            if c in colors:
                px[x + 1, y] = colors[c]
    # Mastil de 4 px con contorno.
    for y in range(8, POLE_HEIGHT + 10):
        px[3, y] = OUTLINE
        px[4, y] = POLE
        px[5, y] = POLE_SHADE
        px[6, y] = OUTLINE
    return img


def build_flag() -> Image.Image:
    width, height = 22, 16
    sheet = Image.new("RGBA", (width * 2, height), (0, 0, 0, 0))
    for frame in range(2):
        img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        px = img.load()
        for x in range(width):
            # La bandera se estrecha hacia la punta y ondea un poco.
            wave = (1 if (x // 5 + frame) % 2 == 0 else 0) if x > 3 else 0
            half = max(1, int((height / 2 - 1) * (1 - x / (width + 2))) )
            top = height // 2 - half + wave
            bottom = height // 2 + half + wave
            for y in range(max(0, top), min(height, bottom)):
                if y == top or y == bottom - 1 or x == width - 1:
                    px[x, y] = OUTLINE
                elif y == top + 1:
                    px[x, y] = FLAG_LIGHT
                elif y >= bottom - 3:
                    px[x, y] = FLAG_SHADE
                else:
                    px[x, y] = FLAG
            if x == 0:
                for y in range(max(0, top), min(height, bottom)):
                    px[x, y] = OUTLINE
        # Estrella pequena cerca del mastil.
        cx, cy = 6, height // 2 + (frame and 0)
        for dx, dy in [(0, -2), (0, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (0, 1), (-1, 2), (1, 2)]:
            px[cx + dx, cy + dy] = STAR
        sheet.paste(img, (frame * width, 0))
    return sheet


def main() -> None:
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/props")
    out.mkdir(parents=True, exist_ok=True)
    build_pole().save(out / "pole.png")
    build_flag().save(out / "flag.png")
    print("props generados en", out)


if __name__ == "__main__":
    main()
