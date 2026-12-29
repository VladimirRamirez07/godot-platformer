"""Genera los assets de los dos estilos visuales (ForgeGUI y Kenney) en la grilla del juego.

Uso:
    python tools/build_skins.py assets
Variables de entorno opcionales con las carpetas de origen:
    FORGEGUI_SRC  carpeta con forgegui_zorro.png, forgegui_escarabajo_objetos.png y forgegui_tiles.png
    KENNEY_SRC    carpeta Tilemap/ del pack "Pixel Platformer" de Kenney (CC0)
Requiere Pillow y numpy.
"""
import os, sys
from collections import Counter
from PIL import Image
import numpy as np

OUT = sys.argv[1]  # carpeta assets/ del proyecto
FG = os.environ.get("FORGEGUI_SRC", "vendor/forgegui")
KN = os.environ.get("KENNEY_SRC", "vendor/kenney/Tilemap")

def segments(img, alpha_min=128):
    a = np.array(img)[:, :, 3] > alpha_min
    cols = a.any(axis=0); segs = []; start = None
    for x, c in enumerate(cols):
        if c and start is None: start = x
        if not c and start is not None: segs.append((start, x - 1)); start = None
    if start is not None: segs.append((start, len(cols) - 1))
    boxes = []
    for s, e in segs:
        rows = np.where(a[:, s:e + 1].any(axis=1))[0]
        boxes.append((s, int(rows[0]), e + 1, int(rows[-1]) + 1))
    return boxes

def pixel_downscale(img, out_w, out_h):
    """Reduce arte pixelado eligiendo el color dominante de cada bloque (nitido)."""
    src = np.array(img.convert("RGBA")); H, W = src.shape[:2]
    out = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0)); px = out.load()
    for y in range(out_h):
        for x in range(out_w):
            x0, x1 = int(x * W / out_w), max(int((x + 1) * W / out_w), int(x * W / out_w) + 1)
            y0, y1 = int(y * H / out_h), max(int((y + 1) * H / out_h), int(y * H / out_h) + 1)
            block = src[y0:y1, x0:x1].reshape(-1, 4)
            opaque = block[block[:, 3] > 128]
            if len(opaque) < len(block) * 0.4:
                continue
            q = (opaque[:, :3] // 12) * 12
            color = Counter(map(tuple, q)).most_common(1)[0][0]
            match = opaque[(q == color).all(axis=1)]
            px[x, y] = tuple(int(v) for v in match[:, :3].mean(axis=0)) + (255,)
    return out

def sheet(frames, fw, fh):
    s = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
    for i, f in enumerate(frames): s.alpha_composite(f, (i * fw, 0))
    return s

def place(art, fw, fh, align="bottom-center", right_margin=1):
    canvas = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    w, h = art.size
    if align == "bottom-right":
        x = fw - w - right_margin
    else:
        x = (fw - w) // 2
    y = fh - h if align.startswith("bottom") else (fh - h) // 2
    canvas.alpha_composite(art, (max(x, 0), max(y, 0)))
    return canvas

def scaled_frames(path, idx, scale, fw, fh, align):
    img = Image.open(path).convert("RGBA"); boxes = segments(img); out = []
    for i in idx:
        b = boxes[i]; crop = img.crop(b)
        w = max(1, round(crop.width / scale)); h = max(1, round(crop.height / scale))
        out.append(place(pixel_downscale(crop, w, h), fw, fh, align))
    return out, boxes

def save(img, rel):
    p = os.path.join(OUT, rel); os.makedirs(os.path.dirname(p), exist_ok=True); img.save(p); print("  ", rel, img.size)

# ---------------- ForgeGUI ----------------
print("ForgeGUI")
fox, boxes = scaled_frames(f"{FG}/forgegui_zorro.png", range(6), 196 / 23.0, 24, 24, "bottom-right")
save(sheet(fox, 24, 24), "skins/forgegui/player.png")
bug, _ = scaled_frames(f"{FG}/forgegui_escarabajo_objetos.png", [0, 1, 2], 104 / 17.0, 24, 24, "bottom-center")
save(sheet(bug, 24, 24), "skins/forgegui/enemy.png")
coin, _ = scaled_frames(f"{FG}/forgegui_escarabajo_objetos.png", [3, 4, 5, 6], 101 / 12.0, 12, 12, "center")
save(sheet(coin, 12, 12), "skins/forgegui/coin.png")
spk, _ = scaled_frames(f"{FG}/forgegui_escarabajo_objetos.png", [7], 120 / 16.0, 16, 16, "bottom-center")
save(spk[0], "skins/forgegui/spikes.png")

tiles_img = Image.open(f"{FG}/forgegui_tiles.png").convert("RGBA")
tb = segments(tiles_img)
# Segmentos: [cesped], [tierra+piedra], [madera+piedra fina], [arbusto]
g = tb[0]; ds = tb[1]; pl = tb[2]; bush = tb[3]
mid = (ds[0] + ds[2]) // 2; pmid = (pl[0] + pl[2]) // 2
crops = {
    "grass": (g[0], g[1], g[2], g[3]),
    "dirt": (ds[0], ds[1], mid, ds[3]),
    "stone": (mid, ds[1], ds[2], ds[3]),
    "platform": (pl[0], pl[1], pmid, pl[3]),
    "crumble": (pmid, pl[1], pl[2], pl[3]),
    "bush": (bush[0], bush[1], bush[2], bush[3]),
}
tile_px = {}
full = g[3] - g[1]
for name, box in crops.items():
    c = tiles_img.crop(box)
    h = max(1, round(c.height * 16 / full))
    t = pixel_downscale(c, 16, h)
    tile_px[name] = place(t, 16, 16, "top") if name in ("platform", "crumble") else place(t, 16, 16, "bottom-center")
def top_place(t):
    canvas = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); canvas.alpha_composite(t, (0, 0)); return canvas
for name in ("platform", "crumble"):
    c = tiles_img.crop(crops[name]); h = max(1, round(c.height * 16 / full))
    tile_px[name] = top_place(pixel_downscale(c, 16, h))
atlas = sheet([tile_px[n] for n in ("grass", "dirt", "stone", "platform")], 16, 16)
save(atlas, "skins/forgegui/tiles.png")
save(tile_px["platform"], "skins/forgegui/platform.png")
save(tile_px["crumble"], "skins/forgegui/crumble.png")
save(tile_px["bush"], "skins/forgegui/bush.png")

# ---------------- Kenney (CC0) ----------------
print("Kenney")
chars = Image.open(f"{KN}/tilemap-characters_packed.png").convert("RGBA")
tiles = Image.open(f"{KN}/tilemap_packed.png").convert("RGBA")
def ch(i): return chars.crop(((i % 9) * 24, (i // 9) * 24, (i % 9) * 24 + 24, (i // 9) * 24 + 24))
def tl(i, box=(1, 1, 17, 17)):
    x, y = (i % 20) * 18, (i // 20) * 18
    return tiles.crop((x + box[0], y + box[1], x + box[2], y + box[3]))
save(sheet([ch(4), ch(5)], 24, 24), "skins/kenney/player.png")
save(sheet([ch(18), ch(19), ch(20)], 24, 24), "skins/kenney/enemy.png")
save(sheet([tl(151, (3, 3, 15, 15)), tl(152, (3, 3, 15, 15))], 12, 12), "skins/kenney/coin.png")
save(tl(68, (1, 2, 17, 18)), "skins/kenney/spikes.png")
save(sheet([tl(2), tl(122), tl(29), tl(146, (1, 0, 17, 16))], 16, 16), "skins/kenney/tiles.png")
save(tl(146, (1, 0, 17, 16)), "skins/kenney/platform.png")
save(tl(147, (1, 0, 17, 16)), "skins/kenney/crumble.png")
save(tl(125, (1, 2, 17, 18)), "skins/kenney/bush.png")

# ---------------- Fondo con parallax (Kenney, compartido) ----------------
bg = Image.open(f"{KN}/tilemap-backgrounds_packed.png").convert("RGBA")
def bgt(i): return bg.crop(((i % 8) * 24, (i // 8) * 24, (i % 8) * 24 + 24, (i // 8) * 24 + 24))
hills = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
for k, i in enumerate([14, 15, 14, 14]): hills.alpha_composite(bgt(i), (k * 24, 0))
for k, i in enumerate([22, 23, 22, 22]): hills.alpha_composite(bgt(i), (k * 24, 24))
save(hills.resize((192, 96), Image.NEAREST), "backgrounds/hills.png")
clouds = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
for k, i in enumerate([8, 10, 8, 10]): clouds.alpha_composite(bgt(i), (k * 24, 0))
arr = np.array(clouds); light = (arr[:, :, :3].min(axis=2) > 235); arr[~light, 3] = 0
save(Image.fromarray(arr).resize((192, 48), Image.NEAREST), "backgrounds/clouds.png")
