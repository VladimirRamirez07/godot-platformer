"""Dibuja en pixel art los props genericos del juego (bandera de meta).

Uso:
    python tools/build_props.py assets/props
Genera pole.png (mastil con esfera), flag.png (bandera de 2 cuadros que ondea)
y beacon.png (faro de piedra: 1 cuadro apagado y 3 cuadros de llama).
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


STONE = (150, 146, 160, 255)
STONE_LIGHT = (190, 186, 198, 255)
STONE_SHADE = (100, 96, 112, 255)
METAL = (92, 70, 58, 255)
METAL_LIGHT = (140, 108, 86, 255)
FIRE_OUT = (255, 236, 140, 255)
FIRE_MID = (255, 160, 48, 255)
FIRE_IN = (232, 72, 36, 255)
EMBER = (110, 60, 50, 255)


def build_beacon() -> Image.Image:
    """Faro de 24x40: pedestal de piedra, cuenco de metal y llama animada."""
    w, h = 24, 40
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    flames = [
        None,
        ["....O.......", "...OO..O....", "...OMO.OO...", "..OMMMOOMO..", "..OMIMMMMO..", ".OMMIIIMMMO.", ".OMIIIIIMMO.", "..OMIIIIMO.."],
        [".......O....", "....O.OO....", "...OMOOMO...", "..OMMMMMO...", "..OMIIMMMO..", ".OMMIIIIMO..", ".OMIIIIIMMO.", "..OMIIIIMO.."],
        ["...O........", "...OO..O....", "..OMO.OMO...", "..OMMOMMMO..", ".OMMIMMIMO..", ".OMIIIIIMMO.", ".OMIIIIIIMO.", "..OMIIIIMO.."],
    ]
    fire = {"O": FIRE_OUT, "M": FIRE_MID, "I": FIRE_IN}
    for frame in range(4):
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = img.load()
        # Pedestal de piedra (16 px de ancho, 22 de alto) con contorno.
        for y in range(18, 40):
            for x in range(4, 20):
                edge = x in (4, 19) or y in (18, 39)
                if edge:
                    px[x, y] = OUTLINE
                elif (y - 18) % 6 == 0 or (x + (6 if ((y - 18) // 6) % 2 else 0)) % 12 == 0:
                    px[x, y] = STONE_SHADE
                elif x < 8:
                    px[x, y] = STONE_LIGHT
                else:
                    px[x, y] = STONE
        # Cuenco de metal.
        for y in range(12, 18):
            inset = (y - 12) // 2
            for x in range(2 + inset, 22 - inset):
                edge = x in (2 + inset, 21 - inset) or y in (12, 17)
                px[x, y] = OUTLINE if edge else (METAL_LIGHT if y == 13 else METAL)
        if flames[frame] is None:
            for x in range(6, 18, 2):
                px[x, 11] = EMBER
        else:
            for dy, row in enumerate(flames[frame]):
                for dx, c in enumerate(row):
                    if c in fire:
                        px[6 + dx, 4 + dy] = fire[c]
        sheet.paste(img, (frame * w, 0))
    return sheet


def main() -> None:
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/props")
    out.mkdir(parents=True, exist_ok=True)
    build_pole().save(out / "pole.png")
    build_flag().save(out / "flag.png")
    build_beacon().save(out / "beacon.png")
    print("props generados en", out)


if __name__ == "__main__":
    main()
