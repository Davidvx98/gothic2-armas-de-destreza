"""Las letras del juego para los idiomas que no usan la pagina de codigos occidental. Hechas con Lato (licencia OFL), como en el Tower Defense.

El juego guarda cada letra en una textura (.TEX) y una tabla con el sitio y el ancho de sus 256 caracteres (.FNT).
"""
import os
import struct
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

LATO = Path(os.environ.get("LATO", Path(os.environ.get("LOCALAPPDATA", ".")) / "Microsoft/Windows/Fonts/LatoWeb-Bold.ttf"))
CLARO, DORADO, TINTA = (255, 252, 240), (255, 205, 90), (28, 22, 16)
# nombre: tamano, alto de linea (el de la original), color y ancho de la textura
LETRAS = {"FONT_DEFAULT": (15, 18, CLARO, 512), "FONT_OLD_10_WHITE": (15, 18, CLARO, 512), "FONT_OLD_10_WHITE_HI": (15, 18, DORADO, 512),
          "FONT_OLD_20_WHITE": (25, 32, CLARO, 1024), "FONT_OLD_20_WHITE_HI": (25, 32, DORADO, 1024), "FONT_10_BOOK": (14, 18, TINTA, 512),
          "FONT_10_BOOK_HI": (14, 18, TINTA, 512), "FONT_20_BOOK": (25, 32, TINTA, 1024), "FONT_20_BOOK_HI": (25, 32, TINTA, 1024)}


def fabricar(pagina):
    """{archivo: bytes} de todas las letras en esa pagina de codigos"""
    mapa = {c: bytes([c]).decode(pagina, "ignore") for c in range(32, 256) if c != 127}
    out = {}
    for nombre, (tamano, alto, color, w) in LETRAS.items():
        f = ImageFont.truetype(str(LATO), tamano)
        sube, baja = f.getmetrics()
        h, base = w // 2, (alto + sube - baja) // 2
        im = Image.new("RGBA", (w, h), color + (0,))
        d = ImageDraw.Draw(im)
        anchos, uv1, uv2, x, y = bytearray(256), [0.0] * 512, [0.0] * 512, 1, 1
        for c, t in mapa.items():
            if not t:
                continue
            ancho = max(1, round(f.getlength(t)))                    # el motor deja 1 px entre letras
            if x + ancho + 3 > w:
                x, y = 1, y + alto + 2 + alto // 8                   # las tildes de las mayusculas asoman por arriba
            assert y + alto < h, f"{nombre} no cabe"
            borde = {} if color == TINTA else {"stroke_width": 1, "stroke_fill": (0, 0, 0)}
            d.text((x, y + base), t, font=f, fill=color, anchor="ls", **borde)
            anchos[c] = ancho
            uv1[2 * c:2 * c + 2] = x / w, y / h
            uv2[2 * c:2 * c + 2] = (x + ancho) / w, (y + alto) / h
            x += ancho + 4
        px = im.tobytes()
        datos = b"".join(struct.pack("<H", a << 12 | r << 8 | g << 4 | b) for r, g, b, a in (((min(15, (v + 8) // 17)) for v in px[i:i + 4]) for i in range(0, len(px), 4)))
        out[f"{nombre}-C.TEX"] = struct.pack("<4s8I", b"ZTEX", 0, 6, w, h, 1, w, h, 0xFFFFFFFF) + datos
        out[f"{nombre}.FNT"] = f"1\n{nombre}.TGA\n".encode() + struct.pack("<2I", alto, 256) + bytes(anchos) + struct.pack("<1024f", *uv1, *uv2)
    return out
