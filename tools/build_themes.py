"""Genera las variantes por mundo tematico (lava, cielo, lago y cumbre) de los tiles y fondos.

Uso:
    python tools/build_themes.py assets
Toma el arte ya generado de cada estilo (assets/skins/<estilo>/tiles.png,
platform.png, crumble.png) y los fondos (assets/backgrounds/hills.png y
clouds.png), y los recolorea por luminancia con una paleta por mundo. Escribe
tiles_<tema>.png y tileset_<tema>.tres en cada estilo y
backgrounds/<capa>_<tema>.png. Requiere Pillow y numpy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

# Paletas de oscuro a claro (por tile del atlas: pasto, tierra, piedra, plataforma).
THEMES = {
    "lava": {
        "tiles": [
            ["#1c0f14", "#4a1e1c", "#8a2f1c", "#d65a1e", "#ffb347"],  # costra de magma
            ["#140b10", "#2b1518", "#40201f", "#5a2c26"],              # roca volcanica
            ["#16121a", "#2e2733", "#4a4150", "#6c6274"],              # basalto
            ["#1a0f12", "#4a2620", "#7a3c24", "#b8612e"],              # tablas chamuscadas
        ],
        "platform": ["#1a0f12", "#4a2620", "#7a3c24", "#b8612e"],
        "crumble": ["#140b10", "#3a1d1c", "#6a2e22", "#a04a2a"],
        "hills": ["#12080c", "#2a1014", "#45181a", "#6b2420"],
        "clouds": ["#2a2026", "#4a3a3e", "#6e5a5a"],
        "sky_top": "#1a0a12",
        "sky_bottom": "#7a2a1c",
    },
    "cielo": {
        "tiles": [
            ["#5d7fbf", "#9ab8e8", "#d6e6fb", "#ffffff"],              # nube con borde
            ["#7f9fd6", "#b8cff2", "#e4eefc", "#f6faff"],              # interior de nube
            ["#8a8fb8", "#b8bde0", "#dcdff5", "#f4f5ff"],              # marmol
            ["#6a5a8a", "#9a86c0", "#cbb8ea", "#efe4ff"],              # nube lila
        ],
        "platform": ["#6a5a8a", "#9a86c0", "#cbb8ea", "#efe4ff"],
        "crumble": ["#7a8ab0", "#a8b8dc", "#d4def4", "#ffffff"],
        "hills": ["#9ab8e8", "#c4d8f6", "#e6f0fc", "#ffffff"],
        "clouds": ["#c8dcf6", "#eef4fe", "#ffffff"],
        "sky_top": "#2f5fb3",
        "sky_bottom": "#a8d4f5",
    },
    "lago": {
        "tiles": [
            ["#5a4a2e", "#a08250", "#d8bc80", "#f4e2b0"],              # arena de la orilla
            ["#3a3024", "#6a5638", "#8e7448", "#ae9160"],              # arena mojada
            ["#2a4048", "#3f6670", "#5e8e94", "#8cbcbc"],              # roca con musgo
            ["#3a2a20", "#6a4c34", "#94704a", "#bc9a6a"],              # madera de muelle
        ],
        "platform": ["#3a2a20", "#6a4c34", "#94704a", "#bc9a6a"],
        "crumble": ["#3a3024", "#6a5638", "#8e7448", "#ae9160"],
        "hills": ["#1e4a52", "#2a6a6e", "#3a8a84", "#5aa898"],
        "clouds": ["#d8eef0", "#f0fafa", "#ffffff"],
        "sky_top": "#3a8ab8",
        "sky_bottom": "#bfe8e6",
    },
    "cumbre": {
        "tiles": [
            ["#5a6488", "#9aa6cc", "#d4dcf2", "#ffffff"],              # nieve
            ["#22202e", "#383548", "#4e4a62", "#66627c"],              # roca de montana
            ["#2a2836", "#46435a", "#68647e", "#8e8aa6"],              # granito
            ["#3a2e3a", "#5e4a5a", "#86707e", "#b09aa6"],              # madera helada
        ],
        "platform": ["#3a2e3a", "#5e4a5a", "#86707e", "#b09aa6"],
        "crumble": ["#4a5070", "#7a84a8", "#b0bad8", "#e4eaf8"],
        "hills": ["#1c1a2a", "#2c2840", "#3e3858", "#544c70"],
        "clouds": ["#c89ab0", "#eac0c8", "#ffe0dc"],
        "sky_top": "#2a1e48",
        "sky_bottom": "#e0907a",
    },
}
SKINS = ["forgegui", "kenney"]


def hex_rgb(value):
    value = value.lstrip("#")
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def recolor(img, ramp):
    """Cambia cada pixel opaco al color de la paleta segun su luminancia relativa."""
    arr = np.array(img.convert("RGBA")).astype(np.float32)
    alpha = arr[:, :, 3] > 0
    if not alpha.any():
        return img
    lum = arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114
    lo, hi = np.percentile(lum[alpha], 3), np.percentile(lum[alpha], 97)
    norm = np.clip((lum - lo) / max(hi - lo, 1.0), 0.0, 1.0)
    colors = np.stack([hex_rgb(c) for c in ramp])
    index = np.clip((norm * len(ramp)).astype(int), 0, len(ramp) - 1)
    out = arr.copy()
    out[:, :, :3] = colors[index]
    out[~alpha, :3] = 0
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def write_tileset(skin_dir, theme):
    source = (skin_dir / "tileset.tres").read_text()
    themed = source.replace("tiles.png", f"tiles_{theme}.png")
    (skin_dir / f"tileset_{theme}.tres").write_text(themed)


def main():
    assets = Path(sys.argv[1] if len(sys.argv) > 1 else "assets")
    for theme, data in THEMES.items():
        for skin in SKINS:
            skin_dir = assets / "skins" / skin
            tiles = Image.open(skin_dir / "tiles.png").convert("RGBA")
            out = Image.new("RGBA", tiles.size, (0, 0, 0, 0))
            for i, ramp in enumerate(data["tiles"]):
                tile = tiles.crop((i * 16, 0, i * 16 + 16, 16))
                out.alpha_composite(recolor(tile, ramp), (i * 16, 0))
            out.save(skin_dir / f"tiles_{theme}.png")
            for name in ("platform", "crumble"):
                recolor(Image.open(skin_dir / f"{name}.png"), data[name]).save(skin_dir / f"{name}_{theme}.png")
            write_tileset(skin_dir, theme)
        for layer in ("hills", "clouds"):
            src = Image.open(assets / "backgrounds" / f"{layer}.png")
            recolor(src, data[layer]).save(assets / "backgrounds" / f"{layer}_{theme}.png")
    print("temas generados:", ", ".join(THEMES))


if __name__ == "__main__":
    main()
