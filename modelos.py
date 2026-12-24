"""Lo comun de las mallas: la clase Malla, y como se escriben mallas y texturas para que las lea Gothic. Las armas, en modelos_bob.py.

Ejes: x a lo largo (punta hacia -x, pomo hacia +x), y de filo a filo, z el grueso. En el juego la mano agarra entre x=0 y x=18.
"""
import io
import math
import struct

import numpy as np
from PIL import Image


class Malla:
    """t: lista de triangulos (textura, 3 puntos, 3 uv, grupo de suavizado). La v de las uv se mide desde arriba."""

    def __init__(self):
        self.t = []

    def une(self, otra, mueve=lambda p: p, espejo=False):
        for tex, p, uv, g in otra.t:
            p = tuple(mueve(np.asarray(q, "f8")) for q in p)
            self.t.append((tex, p[::-1] if espejo else p, uv[::-1] if espejo else uv, g))


def en_3ds(m, nombre):
    """El motor cambia y por z al leer un .3ds; aqui y es el ancho, asi que cae en su sitio."""
    def trozo(i, *p):
        c = b"".join(p)
        return struct.pack("<HI", i, 6 + len(c)) + c
    txt = lambda s: s.encode("ascii") + b"\0"
    indice, caras, por_mat = {}, [], {}
    for tex, p, uv, g in m.t:
        por_mat.setdefault(tex, []).append(len(caras))
        caras.append([indice.setdefault((*(round(float(c), 4) for c in q), round(u, 5), round(1 - v, 5)), len(indice)) for q, (u, v) in zip(p, uv)] + [g])
    mats = b"".join(trozo(0xAFFF, trozo(0xA000, txt(t[:-4])), trozo(0xA020, trozo(0x0011, bytes((200, 200, 200)))), trozo(0xA200, trozo(0xA300, txt(t)))) for t in por_mat)
    listas = b"".join(trozo(0x4130, txt(t[:-4]), struct.pack(f"<H{len(i)}H", len(i), *i)) for t, i in por_mat.items())
    obj = trozo(0x4100, trozo(0x4110, struct.pack("<H", len(indice)), *(struct.pack("<3f", *v[:3]) for v in indice)),
                trozo(0x4140, struct.pack("<H", len(indice)), *(struct.pack("<2f", *v[3:]) for v in indice)),
                trozo(0x4120, struct.pack("<H", len(caras)), *(struct.pack("<4H", *c[:3], 7) for c in caras), listas, trozo(0x4150, *(struct.pack("<I", c[3]) for c in caras))))
    return trozo(0x4D4D, trozo(0x0002, struct.pack("<I", 3)), trozo(0x3D3D, trozo(0x3D3E, struct.pack("<I", 3)), mats, trozo(0x0100, struct.pack("<f", 1.0)), trozo(0x4000, txt(nombre), obj)))


def tex(im):
    """Textura compilada de Gothic (ZTEX, DXT1 con todos sus niveles, del menor al mayor)."""
    niveles, x = [], im.convert("RGB")
    while min(x.size) >= 8:
        s = io.BytesIO()
        x.save(s, "DDS", pixel_format="DXT1")
        niveles.append(s.getvalue()[128:128 + x.width * x.height // 2])
        x = x.resize((x.width // 2, x.height // 2), Image.Resampling.BOX)
    r, g, b = (round(c) for c in np.asarray(im.convert("RGB")).reshape(-1, 3).mean(0))
    return struct.pack("<4s7I", b"ZTEX", 0, 10, im.width, im.height, len(niveles), im.width, im.height) + bytes((b, g, r, 255)) + b"".join(reversed(niveles))


def dibujar(tris, atlas, ancho=760, alto=230, giro=0.5):
    """Vista rapida con z-buffer, solo para la lamina."""
    img, zb = np.full((alto, ancho, 3), 46, "f4"), np.full((alto, ancho), -1e9)
    R = np.array(((1, 0, 0), (0, math.cos(giro), -math.sin(giro)), (0, math.sin(giro), math.cos(giro))))
    q = np.array([p for _, p, _, _ in tris]) @ R.T
    mn, mx = q.reshape(-1, 3).min(0), q.reshape(-1, 3).max(0)
    k = min(ancho * 0.94 / (mx[0] - mn[0]), alto * 0.9 / (mx[1] - mn[1]), 9)
    c = (mn + mx) / 2
    for (tex, _, uv, _), t in zip(tris, q):
        nrm = np.cross(t[1] - t[0], t[2] - t[0])
        nrm /= np.linalg.norm(nrm) + 1e-9
        if nrm[2] <= 0:
            continue
        s = np.stack(((t[:, 0] - c[0]) * k + ancho / 2, alto / 2 - (t[:, 1] - c[1]) * k), 1)
        x0, y0 = np.maximum(np.floor(s.min(0)).astype(int), 0)
        x1, y1 = min(int(s[:, 0].max()) + 2, ancho), min(int(s[:, 1].max()) + 2, alto)
        Y, X = np.mgrid[y0:y1, x0:x1] + 0.5
        d = (s[1, 0] - s[0, 0]) * (s[2, 1] - s[0, 1]) - (s[2, 0] - s[0, 0]) * (s[1, 1] - s[0, 1])
        if abs(d) < 1e-6 or not X.size:
            continue
        b = ((X - s[0, 0]) * (s[2, 1] - s[0, 1]) - (s[2, 0] - s[0, 0]) * (Y - s[0, 1])) / d
        g = ((s[1, 0] - s[0, 0]) * (Y - s[0, 1]) - (X - s[0, 0]) * (s[1, 1] - s[0, 1])) / d
        a = 1 - b - g
        z = a * t[0, 2] + b * t[1, 2] + g * t[2, 2]
        ok = (a >= -0.01) & (b >= -0.01) & (g >= -0.01) & (z > zb[y0:y1, x0:x1])
        im = atlas[tex]
        uu, vv = (a * uv[0][i] + b * uv[1][i] + g * uv[2][i] for i in (0, 1))
        col = im[np.clip((vv * 1024).astype(int), 0, 1023), np.clip((uu * 1024).astype(int), 0, 1023)] * (0.45 + 0.75 * max(0, nrm @ np.array((-0.3, 0.5, 0.81))))
        img[y0:y1, x0:x1][ok], zb[y0:y1, x0:x1][ok] = col[ok], z[ok]
    return np.clip(img, 0, 255).astype("u1")
