"""Dibuja en pixel art los enemigos nuevos y la lava (disenos propios).

Uso:
    python tools/build_enemies.py assets
Genera en assets/enemies/:
  hopper.png   saltarin (slime), 3 cuadros de 16x16: quieto, agachado, saltando
  spiky.png    erizo con puas, 2 cuadros de 16x16 caminando
  flyer.png    murcielago, 2 cuadros de 16x16 aleteando
  fireball.png bola de fuego, 2 cuadros de 12x12
  fish.png     pez espinoso, 2 cuadros de 16x12 nadando
y en assets/props/ lava_0..2.png (16x16, lava ondulada) y water_0..2.png
(16x6, superficie del agua).
Requiere Pillow.
"""
import sys
from pathlib import Path

from PIL import Image

PALETTE = {
    "X": (28, 22, 40, 255),     # contorno
    "W": (255, 250, 236, 255),  # blanco de ojos y brillos
    "K": (20, 16, 28, 255),     # pupila
    # saltarin
    "g": (88, 196, 96, 255), "G": (52, 138, 74, 255), "h": (168, 236, 150, 255),
    # erizo
    "b": (150, 96, 62, 255), "B": (104, 64, 44, 255), "s": (214, 214, 226, 255), "S": (150, 150, 170, 255),
    "p": (246, 196, 160, 255),
    # murcielago
    "v": (126, 82, 168, 255), "V": (82, 52, 118, 255), "l": (176, 136, 214, 255), "r": (232, 72, 72, 255),
    # fuego
    "y": (255, 236, 140, 255), "o": (255, 160, 48, 255), "f": (232, 72, 36, 255),
    # pez
    "c": (240, 120, 92, 255), "C": (190, 72, 70, 255), "e": (255, 196, 150, 255), "t": (252, 214, 96, 255),
}

HOPPER = [
    [  # quieto
        "................", "................", "................", "................",
        "................", "......XXXX......", "....XXhhggXX....", "...XhhggggggX...",
        "..XhgWWggWWggX..", "..XggWKggWKggX..", ".XgggggggggggGX.", ".XggggXXXXgggGX.",
        ".XGgggggggggGGX.", ".XGGgggggggGGGX.", "..XXGGGGGGGGXX..", "....XXXXXXXX....",
    ],
    [  # agachado
        "................", "................", "................", "................",
        "................", "................", "................", ".....XXXXXX.....",
        "...XXhhgggggXX..", "..XhgWWggWWgggX.", ".XggWKggWKggggGX", ".XgggggXXXggggGX",
        "XGggggggggggggGX", "XGGgggggggggGGGX", ".XXGGGGGGGGGGXX.", "..XXXXXXXXXXXX..",
    ],
    [  # saltando
        "......XXXX......", ".....XhhggX.....", "....XhggggggX...", "....XgWWgWWgX...",
        "...XggWKgWKggX..", "...XgggggggggX..", "...XgggXXXgggX..", "...XGggggggggX..",
        "...XGgggggggGX..", "...XGGgggggGGX..", "....XGGgggGGX...", "....XGGGGGGGX...",
        ".....XGGGGGX....", "......XXXXX.....", "................", "................",
    ],
]

SPIKY = [
    [
        "................", "................", "....s..s..s.....", "...sS.sS.sS.s...",
        "..sSSsSSsSSsSs..", "..XSSSSSSSSSSX..", ".XbbbbbbbbbbbbX.", ".XbbbbbbbbbbpppX",
        ".XbbbbbbbbbpWKpX", ".XBbbbbbbbbppppX", ".XBBbbbbbbbbpXX.", "..XBBBBBBBBBBX..",
        "..XXBX..XXBX....", "...XX....XX.....", "................", "................",
    ],
    [
        "................", "................", ".....s..s..s....", "....sS.sS.sS.s..",
        "..sSSsSSsSSsSs..", "..XSSSSSSSSSSX..", ".XbbbbbbbbbbbbX.", ".XbbbbbbbbbbpppX",
        ".XbbbbbbbbbpWKpX", ".XBbbbbbbbbppppX", ".XBBbbbbbbbbpXX.", "..XBBBBBBBBBBX..",
        "...XBX..XBXX....", "....XX...XX.....", "................", "................",
    ],
]

FLYER = [
    [  # alas arriba
        "X..............X", "XX............XX", "XlX....XX....XlX", "XvlX..XvvX..XlvX",
        "XvvlXXvvvvXXlvvX", ".XvvvvWKKWvvvvX.", ".XVvvvvvvvvvvVX.", "..XVVvvrrvvVVX..",
        "...XXVvvvvVXX...", ".....XVVVVX.....", "......XXXX......", "................",
        "................", "................", "................", "................",
    ],
    [  # alas abajo
        "................", "................", "................", ".......XX.......",
        "......XvvX......", ".....XvWKvX.....", "....XvvvvvvX....", "...XvVvrrvVvX...",
        "..XvVVvvvvVVvX..", ".XvlVXVVVVXVlvX.", "XvlX..XXXX..XlvX", "XlX..........XlX",
        "XX............XX", "X..............X", "................", "................",
    ],
]

FISH = [
    [
        "................", "......XXXX......", "....XXttttXX..X.", "...XccccccccXXtX",
        "..XcceeccWKccXtX", ".XcceeeccWKcccXX", ".XcCeeecccccccX.", "..XCCcccccccXXtX",
        "...XCCCCCCCXXttX", "....XXXXXXX..XX.", "................", "................",
    ],
    [
        "................", "......XXXX......", "....XXttttXX....", "...XccccccccX.X.",
        "..XcceeccWKccXtX", ".XcceeecWKccXttX", ".XcCeeeccccccXtX", "..XCCcccccccX.X.",
        "...XCCCCCCCXX...", "....XXXXXXX.....", "................", "................",
    ],
]

FIREBALL = [
    ["....XXXX....", "..XXooooXX..", ".XooyyyyooX.", ".XoyyWWyyoX.", "XooyWWyyyooX", "XoyyyyyyyyoX",
     "XofyyyyyyfoX", "XoffyyyyffoX", ".XoffffffoX.", ".XXoffffoXX.", "...XXXXXX...", "............"],
    ["...XXXX.....", "..XooooXX...", ".XoyyyyooXX.", "XooyWWyyyoX.", "XoyWWyyyyooX", "XoyyyyyyyyoX",
     "XofyyyyyyfoX", ".XoffyyyffoX", ".XoffffffoX.", "..XXoffffXX.", "....XXXXX...", "............"],
]


def draw(rows, width, height):
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in PALETTE:
                px[x, y] = PALETTE[c]
    return img


def sheet(frames, width, height):
    out = Image.new("RGBA", (width * len(frames), height), (0, 0, 0, 0))
    for i, rows in enumerate(frames):
        out.alpha_composite(draw(rows, width, height), (i * width, 0))
    return out


def lava_frames():
    """Lava de 16x16 que se repite a lo ancho: superficie ondulada brillante."""
    import math
    colors = [(255, 236, 140), (255, 172, 56), (236, 96, 32), (176, 44, 28), (110, 22, 26)]
    frames = []
    for f in range(3):
        img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        px = img.load()
        for x in range(16):
            top = 2 + round(1.2 * math.sin((x + f * 5) * math.tau / 16))
            for y in range(top, 16):
                depth = y - top
                if depth == 0:
                    c = colors[0]
                elif depth <= 2:
                    c = colors[1]
                elif depth <= 6:
                    c = colors[2]
                elif depth <= 11:
                    c = colors[3]
                else:
                    c = colors[4]
                # Burbujas que suben.
                if (x * 7 + y * 3 + f * 11) % 37 == 0 and depth > 3:
                    c = colors[1]
                px[x, y] = c + (255,)
        frames.append(img)
    return frames


def water_frames():
    """Superficie del agua de 16x6: cresta clara ondulada y agua debajo."""
    import math
    frames = []
    for f in range(3):
        img = Image.new("RGBA", (16, 6), (0, 0, 0, 0))
        px = img.load()
        for x in range(16):
            top = 1 + round(math.sin((x + f * 5) * math.tau / 16))
            for y in range(top, 6):
                if y == top:
                    c = (224, 246, 255, 235)
                elif y == top + 1:
                    c = (120, 196, 240, 200)
                else:
                    c = (64, 140, 214, 150)
                px[x, y] = c
        frames.append(img)
    return frames


def main():
    assets = Path(sys.argv[1] if len(sys.argv) > 1 else "assets")
    (assets / "enemies").mkdir(parents=True, exist_ok=True)
    sheet(HOPPER, 16, 16).save(assets / "enemies" / "hopper.png")
    sheet(SPIKY, 16, 16).save(assets / "enemies" / "spiky.png")
    sheet(FLYER, 16, 16).save(assets / "enemies" / "flyer.png")
    sheet(FIREBALL, 12, 12).save(assets / "enemies" / "fireball.png")
    sheet(FISH, 16, 12).save(assets / "enemies" / "fish.png")
    for i, frame in enumerate(water_frames()):
        frame.save(assets / "props" / f"water_{i}.png")
    for i, frame in enumerate(lava_frames()):
        frame.save(assets / "props" / f"lava_{i}.png")
    print("enemigos y lava generados")


if __name__ == "__main__":
    main()
