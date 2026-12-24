"""python cabe.py [xx ...]: mide con la letra de verdad si el cuaderno y las fichas caben en pantalla en cada idioma."""
import re
import struct
import sys

import construir
import letras
import traducir

ANCHO, LINEAS = 206, 25         # de una pagina del cuaderno: puntos por linea y lineas, sacados de fotos del juego; por lo bajo, que alguna linea se parte antes


def tabla(fnt):
    i = fnt.index(b"\n", 2) + 1
    return fnt[i + 8:i + 264]


def anchos(pagina, letra):
    """El juego usa la ultima tabla que carga, que en la version occidental es la de Textures_Addon_Menu_English"""
    if pagina != "cp1252":
        return tabla(letras.fabricar(pagina)[letra + ".FNT"])
    for v in ("Textures_Addon_Menu_English.vdf", "Textures_Fonts_Apostroph.vdf"):
        for n, b in construir.leer_vdf(construir.JUEGO / "Data" / v, lambda n: n.upper().endswith("/" + letra + ".FNT")).items():
            return tabla(b)


def mide(t, a, pagina):
    return sum(a[c] + 1 for c in t.encode(pagina))


def parte(texto, a, pagina, ancho=ANCHO):
    lineas, actual = [], ""
    for p in texto.split(" "):
        nueva = f"{actual} {p}".strip()
        if actual and mide(nueva, a, pagina) > ancho:
            lineas.append(actual)
            nueva = p
        actual = nueva
    return lineas + [actual]


def paginas():
    """[(pliego, lado, [parrafos])] del cuaderno, en espanol"""
    t, out, pliego = (traducir.RAIZ / "scripts/AD_Historia.d").read_text("utf-8"), {}, 0
    for l in t.split("\n"):
        m = re.search(r"Patch_AD_Pliego == (\d)", l)
        pliego = int(m[1]) if m else pliego
        m = re.search(r'Parrafo \(d, (\d), "(.*)"\)', l)
        if m:
            out.setdefault((pliego, int(m[1])), []).append(m[2])
    return out


if __name__ == "__main__":
    for c in sys.argv[1:] or traducir.IDIOMAS:
        pagina, d = traducir.IDIOMAS[c][1], traducir.cargar(c)
        a, w = anchos(pagina, "FONT_10_BOOK"), anchos(pagina, "FONT_OLD_10_WHITE")
        cuentas = {(p + 1, "ID"[lado]): sum(len(parte(d[t], a, pagina)) + 1 for t in ps) - 1 + 2 * lado for (p, lado), ps in paginas().items()}
        fichas = {t: mide(d[t], w, pagina) for t, (que, _) in traducir.textos().items() if que == "ficha de arma"}
        print(c, "lineas por pagina", list(cuentas.values()), "| no caben:", [k for k, v in cuentas.items() if v > LINEAS] or "ninguna", "| ficha mas ancha", max(fichas.values()), "|", d[max(fichas, key=fichas.get)])
