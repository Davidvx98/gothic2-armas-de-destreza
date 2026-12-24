"""Las mallas buenas de las armas: cada pintura de imagenes/recortadas se calca, Bob levanta y suelda las piezas y la misma pintura hace de textura.

Mismos ejes que modelos.py: x a lo largo (punta hacia -x), y el ancho, z el grueso, la mano entre x=0 y x=18.
Reparto: aqui se calca el contorno y se escribe bob/AD_X.pipe; bob.exe hace los volumenes, la union y la limpieza; aqui se ponen uv y suavizado
y queda bob/AD_X.obj, que es lo unico que lee ARMAS. Rehacer, comprobar y dibujar bob/lamina3d.png: `python modelos_bob.py [AD_X ...]`.
"""
import math
import subprocess
import sys
from functools import partial
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import modelos

AQUI = Path(__file__).parent
BOB = AQUI / "bob"
ACLARA = 0.8                                         # las pinturas salen mas oscuras que las armas del juego (80 de media, y ellas 117)
MARGEN = 6                                           # pixeles libres alrededor del arma en la textura

# x de la punta y del pomo sobre la pintura, fila de la pintura que es y=0, alto de la textura, y cuanto se corre al final
# (x, y) para que el puno caiga en la mano. Los puntos de las recetas de abajo estan medidos antes de correrla.
MEDIDAS = dict(AD_AGUIJON=(-31.5, 15.7, 180.0, 256, 0, 0), AD_ESTILETE=(-38.5, 14.1, 140.2, 256, 0, 0), AD_KRIS=(-42.5, 13, 200.3, 256, 0, 0),
               AD_SUSURRO=(-39.5, 16, 166.7, 256, 0, 0), AD_DAMA=(-85.5, 18.1, 150.9, 256, 0, -1.1), AD_ROPERA=(-89.5, 19, 243.3, 512, 0, 1.45),
               AD_SAQUEADORA=(-77.5, 16.9, 298.7, 512, 2.5, -2.9), AD_INSACIABLE=(-87.5, 20.4, 195.7, 512, 0, 0),
               AD_DRAGON=(-93.5, 22.7, 130.9, 256, 0, 0), AD_GEMELA=(-41.5, 17.4, 249.1, 512, 0, 0), AD_SOL=(-73.5, 19.1, 150.5, 256, 0, 0),
               AD_LUNA=(-73.5, 19.1, 136.1, 256, 0, 0), AD_CUERVO=(-81.5, 20.6, 266.2, 512, 2.3, 0.6),
               AD_TORBELLINO=(-78, 90, 107.5, 256, 0, 0), AD_MENGUANTE=(-92, 104, 254.9, 512, 0, 0),
               AD_FILO=(-48, 18, 161.2, 256, 2, 0))

# Secciones: (a lo ancho, a lo grueso) de -1 a 1. El sable tiene el filo en a=-1 y el lomo plano en a=1.
ROMBO = [(1, 0), (0, 1), (-1, 0), (0, -1)]
LENTE = [(1, 0), (.55, .75), (0, 1), (-.55, .75), (-1, 0), (-.55, -.75), (0, -1), (.55, -.75)]
CANAL = [(1, 0), (.3, 1), (0, .45), (-.3, 1), (-1, 0), (-.3, -1), (0, -.45), (.3, -1)]
SABLE = [(1, .38), (.25, 1), (-1, 0), (.25, -1), (1, -.38)]
PLACA = [(1, .45), (.6, 1), (-.6, 1), (-1, .45), (-1, -.45), (-.6, -1), (.6, -1), (1, -.45)]
redonda = lambda n: [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n)) for i in range(n)]


def curva(p, paso=0.1):
    """Curva suave que pasa por los puntos (cada uno con las columnas que sea), en trozos de mas o menos `paso`."""
    p = np.array(p, "f8")
    q = np.vstack((2 * p[0] - p[1], p, 2 * p[-1] - p[-2]))
    sale = []
    for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
        n = max(2, round(float(np.linalg.norm((c - b)[:2])) / paso))
        t = np.arange(n)[:, None] / n
        sale.append(b + t * ((c - a) / 2 + t * (a - 2.5 * b + 2 * c - d / 2 + t * (1.5 * (b - c) + (d - a) / 2))))
    return np.vstack((*sale, p[-1:]))


def simplifica(P, tol):
    """Indices que bastan para seguir P (n puntos de las dimensiones que sea) sin apartarse mas de tol."""
    guarda, pila = {0, len(P) - 1}, [(0, len(P) - 1)]
    while pila:
        a, b = pila.pop()
        if b - a > 1:
            t = np.clip((P[a:b + 1] - P[a]) @ (P[b] - P[a]) / max(1e-9, (P[b] - P[a]) @ (P[b] - P[a])), 0, 1)
            d = np.linalg.norm(P[a:b + 1] - P[a] - t[:, None] * (P[b] - P[a]), axis=1)
            i = a + int(d.argmax())
            if d.max() > tol:
                guarda.add(i)
                pila += [(a, i), (i, b)]
    return sorted(guarda)


def pliega(xs, ys, chata):
    """uv de lo redondo con el eje a lo largo de x: lo pintado a menos de 45 grados del frente se repite en espejo por arriba y por abajo.

    Asi las vueltas del cuero siguen en el canto en vez de estirarse. Sale exacto si hay vertices cada 45 grados.
    """
    xs, ys = np.array(sorted(zip(xs, ys))).T

    def uv(p):
        yc = np.interp(p[:, 0], xs, ys)
        r = np.hypot(p[:, 1] - yc, p[:, 2] / chata) + 1e-9
        b = (p[:, 1] - yc) / r
        return np.stack((p[:, 0], yc + r * np.sign(b) * np.minimum(abs(b), np.sqrt(np.maximum(0, 1 - b * b)))), 1)
    return uv


def en_loft(anillos):
    return "loft([" + ", ".join("[" + ", ".join("(%.3f, %.3f, %.3f)" % tuple(p) for p in a) + "]" for a in anillos) + "])"


class Arma:
    def __init__(self, nombre):
        x0, x1, self.fila, *_ = MEDIDAS[nombre]
        self.alfa = np.asarray(Image.open(AQUI / "imagenes" / "recortadas" / f"{nombre}.png"))[..., 3] > 128
        xs = np.where(self.alfa.any(0))[0]
        self.k = (x1 - x0) / (xs[-1] - xs[0])        # cm por pixel
        self.ox = x0 - xs[0] * self.k
        self.nombre, self.extremos, self.guion, self.uvs = nombre, (x0, x1), [], {}

    def pieza(self, tipo, texto, uv=None):
        """tipo: h hoja, p lo demas. uv: que punto (x, y) de la pintura le toca a cada punto (x, y, z); si no se dice, el que tiene delante."""
        self.uvs[f"{tipo}{len(self.guion)}"] = uv or (lambda p: p[:, :2])
        self.guion.append(f"{tipo}{len(self.guion)} = {texto}")

    def bola(self, x, y, r, chata=1):
        self.pieza("p", f"sphere({r}, segs=16, rings=7) | rot(0, 90, 0) | scale(1, 1, {chata}) | move({x}, {y}, 0)", pliega([x], [y], chata))

    def px(self, p):
        p = np.asarray(p)
        return np.stack(((p[..., 0] - self.ox) / self.k, self.fila - p[..., 1] / self.k), -1)

    def rayo(self, p, d, tope):
        """Cuanto arma pintada hay desde p en la direccion d; nan si pasa de tope (ahi se junta con otra pieza)."""
        s = np.arange(0, tope, self.k / 3)
        c, f = np.round(self.px(p + s[:, None] * d)).astype(int).T
        fuera = np.where((c < 0) | (f < 0) | (c >= self.alfa.shape[1]) | (f >= self.alfa.shape[0]) | ~self.alfa[f.clip(0, self.alfa.shape[0] - 1), c.clip(0, self.alfa.shape[1] - 1)])[0]
        return s[fuera[0]] if len(fuera) else np.nan

    def barra(self, camino, seccion=8, grueso=.85, tope=2.5, tol=.07, mete=0, tipo="p", suave=True, puntas="", mango=False):
        """Pieza que sigue el camino (x, y) y toma su ancho de la pintura; con (x, y, r) el ancho va dicho. grueso: z respecto al ancho.

        Donde la pintura se funde con otra pieza (mas ancho que tope) se usa el ancho de los vecinos. mete: cm que entra en la pieza anterior.
        mango: es un palo redondo a lo largo de x, con la pintura plegada alrededor. puntas: "i", "f" o "if" si el inicio o el fin acaban afilados; se alargan hasta donde llegue la pintura.
        """
        q = curva(camino) if suave else np.vstack([curva((a, b))[:-1] for a, b in zip(camino, camino[1:])] + [camino[-1:]])
        t = np.gradient(q[:, :2], axis=0)
        if not suave:                                # codos: la normal gira poco a poco
            t = np.stack([np.convolve(np.pad(t[:, i], 5, "edge"), np.ones(11) / 11, "valid") for i in (0, 1)], 1)
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
        n = np.stack((-t[:, 1], t[:, 0]), 1) * (np.where(t[:, :1] < 0, -1, 1) if tipo == "h" else 1)      # en las hojas, siempre hacia arriba
        c, r = q[:, :2], q[:, 2] if q.shape[1] == 3 else None
        fin = {}
        if r is None:
            lados = []
            for signo in (1, -1):
                w = np.array([self.rayo(p, signo * d, tope) for p, d in zip(c, n)])
                ok = np.where(~np.isnan(w))[0]
                lados.append(np.interp(np.arange(len(w)), ok, w[ok]) if len(ok) else w * 0 + tope)
            c, r = c + n * ((lados[0] - lados[1]) / 2)[:, None], (lados[0] + lados[1]) / 2
            for e, j, signo in (("i", 0, -1), ("f", -1, 1)):
                if e in puntas:
                    fin[e] = [(*(c[j] + signo * t[j] * (.05 + np.nan_to_num(self.rayo(c[j], signo * t[j], 3)))), 0)]
        i = simplifica(np.hstack((c + n * r[:, None], c - n * r[:, None])), tol)
        forma = np.array(redonda(seccion) if isinstance(seccion, int) else seccion)
        z = [grueso(j / (len(c) - 1), r[j]) if callable(grueso) else grueso * r[j] for j in i]
        anillos = [[(*(c[j] + a * r[j] * n[j]), b * g) for a, b in forma] for j, g in zip(i, z) if r[j] > .04]
        if mete:
            anillos.insert(0, [(x - t[0][0] * mete, y - t[0][1] * mete, g) for x, y, g in anillos[0]])
        if r[-1] <= .04:
            fin["f"] = [(*c[-1], 0)]
        self.loft(tipo, [a for a in (fin.get("i"), *anillos, fin.get("f")) if a], pliega(*c.T, grueso) if mango else None)

    def loft(self, tipo, anillos, uv=None):
        self.pieza(tipo, en_loft(anillos), uv)

    def hoja(self, x0, y0, seccion, grueso, x1=None, mete=2, tol=.09, afina=.5):
        """Hoja desde la guarda (x0, y0) hasta la punta: el camino es el centro de la pintura columna a columna."""
        c0, f = np.round(self.px((x0, y0))).astype(int)
        c1 = int(np.round(self.px((self.extremos[0] if x1 is None else x1, 0))[0]))
        centros = []
        for c in range(c0, c1, 1 if c1 > c0 else -1):
            filas = np.where(self.alfa[:, c])[0]
            if not len(filas):
                break
            f = filas[abs(filas - f).argmin()]       # la tira de pintura que sigue a la de la columna anterior
            huecos = np.where(~self.alfa[:, c])[0]
            a, b = max(huecos[huecos < f], default=-1) + 1, min(huecos[huecos > f], default=len(self.alfa)) - 1
            f = (a + b) / 2
            centros.append((c * self.k + self.ox, (self.fila - f) * self.k))
        # un punto del camino cada cm y medio, promediando: las mellas no tuercen la hoja
        centros = np.array(centros)
        cada = max(1, round(1.5 / self.k))
        camino = [centros[0]] + [centros[max(0, i - cada // 3):i + cada // 3 + 1].mean(0) for i in range(cada, len(centros) - cada // 2, cada)] + [centros[-1]]
        self.barra(camino, seccion, lambda s, r: min(grueso / 2 * (1 - afina * s), r * .85), tope=9, tol=tol, mete=mete, tipo="h", puntas="f")

    def disco(self, x, y, perfil, lados=16, estira=1):
        """Pieza redonda tumbada en el plano del arma (disco, gema, remache). perfil: (radio, z) del centro al borde; la otra cara sale igual."""
        p = perfil + [(r, -z) for r, z in reversed(perfil) if z]
        self.pieza("p", f"revolve({p}, segs={lados}) | scale(1, {estira}, 1) | move({x}, {y}, 0)")

    def domo(self, contorno, centro, capas):
        """Bulto con el contorno dado, igual por las dos caras. capas: (escala hacia el centro, z) de fuera hacia dentro; la ultima, escala 0."""
        c, p = np.array(centro), np.array(contorno)
        arriba = [[(*(c + (q - c) * e), z) for q in p] if e else [(*c, z)] for e, z in capas]
        abajo = [[(x, y, -z) for x, y, z in a] for a in reversed(arriba)]
        self.loft("p", abajo[:-1] + ([abajo[-1]] if capas[0][1] else []) + arriba)


espejo = lambda p: [(x, -y, *r) for x, y, *r in p]


def aguijon(m):                                      # guarda de colmillos en media luna y hoja de laurel con canal
    m.hoja(-.7, 0, CANAL, 1.7)
    cuerno = [(.65, 0), (.4, 1.9), (-.5, 3.1), (-2, 3.65), (-4.3, 3.92)]
    m.barra(espejo(cuerno)[:0:-1] + cuerno, LENTE, .95, tope=1.75, puntas="if")
    m.barra([(1.9, 0), (12.7, 0)], 8, .82, tope=2, mete=1, mango=True)
    m.bola(14.05, 0, 1.65)


def estilete(m):                                     # aguja de tres caras y cruz con bolas
    m.hoja(-.8, 0, ROMBO, 1.7, afina=.75)
    m.barra([(-.13, -2.2), (-.13, 2.2)], PLACA, .95, tope=.8, mete=.2)
    for s in (1, -1):
        m.bola(-.13, 2.78 * s, .72)
    m.barra([(.4, 0), (11.6, 0)], 8, .85, mete=.4, tol=.05, mango=True)
    m.bola(12.6, 0, 1.5)


def kris(m):                                         # hoja ondulada, guarda torcida y puno de pistola
    m.hoja(-3.2, 1.4, LENTE, 1.3, tol=.1)
    m.barra([(-2.3, 5.4), (-2.45, 4.4), (-1.5, 3), (-.7, 1.6), (-.45, 0), (-.5, -1.6), (-.6, -2.4), (-.35, -3.4)], PLACA, 1.3, tope=1.35)
    m.barra([(.6, 0), (4, 0), (8, .5), (10.3, 1.3), (12.7, 3.05)], 8, .85, mete=.6, mango=True, puntas="f")


def susurro(m):                                      # hoja recta con canal y dos puas hacia la mano
    m.hoja(-2.3, 0, CANAL, 1.2)
    m.domo([(-2.03, 1.4), (-1.35, 0), (-2.03, -1.4), (-.1, -1.4), (0, 0), (-.1, 1.4)], (-1, 0), [(1, .8), (.75, 1.35), (0, 1.35)])
    for s in (1, -1):
        m.barra([(-1, 1.1 * s), (.55, 3.85 * s), (3, 4.42 * s)], ROMBO, .95, tope=1, suave=False, puntas="f")
    m.barra([(0, 0), (15.8, 0)], 8, .82, mete=.5, puntas="f", mango=True)


def dama(m):                                         # florete con cazoleta hueca y arco
    m.hoja(-3.2, 1, ROMBO, 1.6)
    m.pieza("p", "revolve([(0.01, -3.05), (1.6, -2.95), (3.2, -2.1), (4.6, -.8), (5.75, .85), (6.5, 1.1), (6.5, 1.75), (5.6, 1.75), (4.2, -.3), (2.9, -1.6), (1.5, -2.35), (0.01, -2.45)], segs=16)"
                 " | rot(0, 90, 0) | rot(0, 0, 2) | move(.15, .85, 0)", pliega([0], [.85], 1))
    m.barra([(2.1, 1.05), (4, 1.05), (9, 1.05), (13.3, 1.25), (17.95, 1.2)], 8, .85, tope=1.95, mete=4.7, puntas="f", mango=True)
    m.barra([(2.35, -4), (4, -4.8), (7, -5.35), (10, -4.85), (12.4, -3.3), (13.7, -1.2), (14, .2)], 6, 1, tope=.5, mete=3.2)


def ropera(m):                                       # gavilanes largos, plato y arco
    m.hoja(-4.3, -1.5, ROMBO, 1.6)
    m.pieza("p", "revolve([(0.01, .35), (3.7, .15), (4, -.1), (4, -.6), (3.7, -.85), (0.01, -.35)], segs=16) | rot(0, 90, 0) | move(-3.35, -1.7, 0)",
            lambda p: np.stack((16.7 + p[:, 2] * .5, (p[:, 1] + 1.7) * .5 - 1.4), 1))     # de canto no hay pintura del plato: toma el laton del pomo
    m.barra([(-2.23, 12.7), (-2.23, -15.7)], 6, 1, tope=1, tol=.09, puntas="if")
    m.barra([(-1.6, -1.45), (14.5, -1.45)], 8, .85, tope=2.2, mete=2.5, mango=True)
    m.bola(16.7, -1.4, 2.28)
    m.barra([(-1.6, .9), (-.9, 2.8), (.5, 4.85), (3, 6.25), (6, 6.55), (9, 6.2), (12, 4.8), (14, 2.8), (15.45, .8)], 6, 1, tope=.8, mete=.8)


def saqueadora(m):                                   # concha, arco ancho y voluta
    m.hoja(-12.9, 2.1, SABLE, 1.6, mete=5)
    concha = [(-3.8, 5), (-4.2, 7.7), (-5.6, 8), (-7.3, 7.95), (-8.9, 7.4), (-10.3, 6.9), (-11.4, 5.9), (-12.2, 4.8), (-12.85, 3.3), (-12.9, 1.9), (-12.6, .6),
              (-12, -.9), (-11.2, -2.1), (-10, -3), (-8.6, -3.6), (-7.4, -3.8), (-5.8, -4.5), (-4.2, -3.4), (-3.9, -1), (-3.8, 2)]
    m.domo(concha, (-5.4, 2.2), [(1, .35), (.82, 1.5), (.5, 2.3), (0, 2.6)])
    m.disco(-5.45, 2.15, [(0, 3), (.45, 2.85), (.7, 2.3)], 8)
    for y in (7.2, -2.95):
        m.disco(-5.1 if y > 0 else -5.5, y, [(0, 1.5), (.35, 1.4), (.55, .9)], 8)
    m.barra([(-4.2, 2.2), (-4.2, 7.5), (-4.1, 10.2), (-4.7, 12.1), (-6.2, 12.9), (-7.35, 12.4)], 8, 1.1, tope=1.3)
    m.disco(-7.05, 12.05, [(0, 1), (.6, .8), (.88, 0)], 10)
    m.barra([(-4.6, 0), (-4.9, -2.8), (-3.4, -5.3), (-.5, -6.6), (2.5, -6.8), (6, -6), (9, -4.3), (11.4, -1.8), (12.6, .5)], 8, 1.35, tope=1.15, tol=.1)
    m.barra([(-3.4, 2.95), (11.9, 2.75)], 8, .82, tope=2.7, mete=1, mango=True)
    m.bola(14.02, 2.78, 2.86, .9)


def insaciable(m):                                   # garras con arista, gema en rombo y pomo de puas
    m.hoja(-6.5, 0, ROMBO, 1.7, tol=.12)
    alto = [(-1.7, .5), (-1.7, 3.2), (-1.65, 5.6), (-1.85, 7.5), (-2.8, 9), (-4.6, 9.8), (-6.7, 9.15)]
    bajo = [(-1.75, -.5), (-1.7, -3.2), (-1.65, -5.8), (-1.85, -7.7), (-2.8, -9.2), (-4.6, -10.1), (-6.7, -9.6)]
    for p in (alto, bajo):
        m.barra(p, ROMBO, .95, tope=1.75, tol=.12, puntas="f")
    for p in ([(-3.9, 1), (-5.1, 2.5), (-6.4, 4), (-8, 4.75), (-9.6, 4.4), (-10.7, 3.4)], [(-3.9, -1), (-5.1, -2.6), (-6.4, -4.2), (-8, -5), (-9.6, -4.6), (-10.7, -3.6)]):
        m.barra(p, ROMBO, .95, tope=1.15, tol=.12, puntas="f")
    m.domo([(-6.7, 0), (-4.2, 1.6), (-2.4, 3), (-.6, 1.8), (1.2, 0), (-.6, -1.8), (-2.4, -3.1), (-4.2, -1.6)], (-2.4, 0), [(1, .3), (.75, 1.75), (0, 1.8)])
    m.domo([(-4.9, 0), (-2.4, 1.8), (-.8, 0), (-2.4, -1.85)], (-2.4, 0), [(1, 1.5), (0, 2.6)])
    m.barra([(.3, 0), (17.3, 0)], 8, .82, tope=2.35, mete=1, mango=True)
    m.barra([(17, 0), (20.2, 0)], ROMBO, 1, tope=1.2, mete=.8, puntas="f")
    m.barra([(16.2, 0, 1.3), (16.25, 1.9, 1), (16.25, 3.7, 0)], ROMBO, 1)
    m.barra([(16.2, 0, 1.3), (16.25, -1.9, 1), (16.25, -3.95, 0)], ROMBO, 1)
    m.loft("p", [[(16.25, 0, -3.4)]] + [[(16.25 + 1.1 * a, 1.1 * b, z) for a, b in ROMBO] for z in (-1.2, 1.2)] + [[(16.25, 0, 3.4)]])


def dragon(m):                                       # aguja de diente, guarda de cuernos
    m.hoja(-1.8, .1, LENTE, 2.4, mete=2.5)
    alto = [(.9, 0), (.1, 2), (-1.1, 3.7), (-3, 5.3), (-5.6, 6.35), (-8, 6.9), (-10, 7)]
    bajo = [(.9, 0), (.1, -2.2), (-1.1, -4), (-3, -5.6), (-5.6, -6.9), (-8, -7.5), (-10.3, -7.75)]
    m.barra(alto[:0:-1] + bajo, 8, .95, tope=1.9, puntas="if")
    m.barra([(1, .9), (2.3, 2.75), (4.8, 4.4)], 6, .9, tope=.95, puntas="f")
    m.barra([(1, -.9), (2.4, -2.95), (4.9, -4.45)], 6, .9, tope=.95, puntas="f")
    m.disco(.88, 0, [(0, 2.4), (.7, 2.2), (1.2, 1.4)], 10)
    m.barra([(3, -.05), (9, 0), (16.5, .4)], 8, .85, tope=2.4, mete=2, mango=True)
    m.barra([(16.4, .4), (18, .65), (20.2, 1.95), (21.7, 3.6), (22.55, 5)], 8, .85, tope=2.3, mete=.4, puntas="f")


def gemela(m):                                       # daga ancha: floron, volutas y anilla
    m.hoja(-6.3, 0, CANAL, 1.7, mete=4)
    m.domo([(-6.1, 0), (-4.6, .8), (-3.6, 2), (-3.2, 3.6), (-2.2, 3.9), (-1.35, 2.7), (-.9, 0), (-1.35, -2.7), (-2.2, -3.9), (-3.2, -3.6), (-3.6, -2), (-4.6, -.8)],
           (-2.5, 0), [(1, .7), (.7, 1.75), (0, 2)])
    for s in (1, -1):
        m.barra([(-2.4, 1.5 * s), (-2.4, 3.5 * s), (-2.55, 5 * s), (-3.1, 6.05 * s), (-4, 6.55 * s), (-4.6, 6.5 * s)], 8, 1, tope=1.1)
        m.disco(-4.47, 5.8 * s + (0 if s > 0 else -.05), [(0, 1.1), (.6, .9), (.9, 0)], 12)
    m.barra([(-.75, 0), (13.1, 0)], 8, .8, tope=2.8, mete=1, mango=True)
    m.pieza("p", "torus(2.12, .44, segs=18, rings=6) | move(14.85, .07, 0)")


def _sable_astro(m, puno, mete):
    m.hoja(-5.7, 0, SABLE, 1.5, mete=3)
    m.barra([(puno, 0), (15.6, 0)], 8, .8, tope=2.95, mete=mete, mango=True)
    m.barra([(15.5, 0), (18.95, 0)], 16, .8, puntas="f", mango=True, tope=2.95)


def sol(m):                                          # disco con reborde y rayos ondulados
    _sable_astro(m, 2, .7)
    m.disco(-1.75, .35, [(0, 1.3), (2.4, 1.15), (2.75, 1.45), (3.1, 1.3), (3.35, .6)], 20)
    for x0, y0, x1, y1, x2, y2 in ((-1.75, 2.8, -1.7, 4.8, -1.62, 6.5), (-3.6, 2.5, -4.5, 3.7, -5.4, 4.75), (0, 2.3, 1, 3.5, 2, 4.65),
                                   (-1.75, -2.2, -1.75, -4, -1.8, -5.9), (-3.6, -1.8, -4.7, -3, -5.5, -4), (0, -1.8, .8, -2.9, 1.85, -4.1)):
        m.barra([(x0, y0), (x1, y1), (x2, y2)], 6, .85, tope=1, puntas="f")


def luna(m):                                         # creciente gruesa en medio, cuernos hacia el pomo
    _sable_astro(m, -1.2, 1.3)
    alto = [(-3.6, 0), (-3.4, 1.7), (-2.6, 3.4), (-1.2, 4.7), (.6, 5.45), (2.8, 5.6)]
    m.barra(espejo(alto)[:0:-1] + alto, PLACA, .95, tope=1.65, puntas="if")


def cuervo(m):                                       # alas abiertas y cabeza de cuervo
    m.hoja(-8.3, -.2, SABLE, 1.5, mete=3, tol=.12)
    alas = (([(-5.6, 0), (-5.75, 2.5), (-6.6, 5.2), (-5.7, 7.3), (-3, 8.9), (.2, 10), (1.95, 11.7)],
             [[(-5.6, 5.9, .9), (-3, 7.4, .75), (-.2, 7.95, .55), (1.5, 8.85, 0)], [(-5.4, 4.6, .9), (-3, 5.6, .75), (-1, 6.05, .5), (.5, 6.7, 0)],
              [(-5.4, 3.5, .8), (-3.4, 4.3, .65), (-1.9, 4.45, .45), (-1, 4.65, 0)], [(-5.3, 2.4, .7), (-3.7, 2.9, .5), (-2.35, 3.35, 0)]]),
            ([(-5.7, -1), (-6.2, -3.7), (-7.6, -5.8), (-6.9, -7.7), (-4.5, -9.5), (-1.7, -11.3), (-.15, -13.4)],
             [[(-6.6, -6, .95), (-4, -8, .75), (-1.6, -9.3, .55), (-.1, -10.6, 0)], [(-6.2, -5, .9), (-3.7, -6.7, .7), (-1.8, -7.4, .45), (-.85, -8.3, 0)],
              [(-6, -4, .8), (-3.7, -5.3, .55), (-1.85, -6, 0)], [(-5.6, -3.2, .7), (-4, -4, .45), (-2.95, -4.5, 0)]]))
    for i, (brazo, plumas) in enumerate(alas):
        m.barra(brazo, 6, .95, tope=1.05, tol=.12, puntas="f")
        for p in plumas:
            m.barra(p, ROMBO, .8, tol=.15)
    m.barra([(-7.55, -.32, 3), (-6.65, -.28, 3.02)], 8, .62, mango=True)
    m.barra([(-4.2, -.6, 2.85), (-3.15, -.5, 2.9)], 8, .62, mango=True)
    m.barra([(-2.4, -.6), (14.2, -.8)], 8, .8, tope=3.1, mete=4, mango=True)
    m.barra([(14.2, -.7), (16, -.65), (17.8, -1.2), (19.2, -2.3), (20, -3.7), (20.3, -4.9)], 8, .8, tope=2.5, mete=.6, puntas="f")
    m.disco(16.05, 0, [(0, 2.05), (.5, 2), (.9, 1.75), (1, 1)], 10)


def _doble(m, corte0, corte1, grueso, tol):
    m.barra([(corte0, 0), (corte1, 0)], 8, .85, tope=5, tol=tol, mete=.1, mango=True)
    izq, der = m.extremos
    m.hoja(corte0 - .6, 0, SABLE, grueso, x1=izq, mete=3)
    m.hoja(corte1 + .6, 0, [(-a, b) for a, b in SABLE][::-1], grueso, x1=der, mete=3)


def torbellino(m):
    _doble(m, -21.1, 32.7, 1.7, .11)


def menguante(m):
    _doble(m, -39, 51.3, 1.9, .14)
    m.disco(6.1, 0, [(0, 2.9), (1.2, 2.6), (1.9, 2.1), (2.5, 1)], 12, 1.27)
    for s in (-1, 1):
        m.barra([(6.1 + 1.5 * s, .1, 2), (6.1 + 4.7 * s, .1, .15)], ROMBO, 1.15)


def filo(m):                                         # lomo ancho, garfio hacia la mano, pua hacia la hoja y pomo de capucha hueca
    m.hoja(-5.8, -.2, [(1, .85), (.3, 1), (-1, 0), (.3, -1), (1, -.85)], 1.3, mete=3, afina=.4)
    m.domo([(-4.3, 2.45), (-3.9, 1.2), (-3.85, 0), (-4, -1.2), (-4.4, -2.45), (-3.2, -2.9), (-1.95, -2.45), (-1.95, 0), (-1.9, 2.1), (-3, 2.6)],
           (-2.9, 0), [(1, 1), (.72, 1.8), (0, 1.95)])
    m.barra([(-2.9, 1.2), (-2.75, 2.6), (-2.3, 3.75), (-1.3, 4.4), (0, 4.52), (1.2, 4.12)], ROMBO, .95, tope=1.25, puntas="f")
    m.domo([(-8.6, -3.57), (-6.9, -3), (-5.3, -2.65), (-4.4, -2.4), (-3.2, -1.8), (-2.3, -2.55), (-3.1, -3.3), (-3.5, -4.35), (-4.6, -3.95), (-6.3, -3.65)],
           (-3.9, -3), [(1, 0), (.5, .85), (0, 1.1)])
    m.barra([(-1.6, -.1), (13.1, 0)], 8, .82, tope=2.5, mete=1, mango=True)
    m.domo([(13.05, 1.9), (13.9, 2.3), (14.7, 3), (15.6, 3.4), (16.4, 3.05), (16.9, 2.6), (17.3, 1.7), (17.65, .6), (17.9, -.6), (18, -1.7), (17.6, -2.05),
            (16.9, -2.3), (16.15, -2.85), (14.9, -2.55), (13.9, -2.2), (13.05, -1.9)], (15.9, .1), [(1, .9), (.85, 1.7), (.62, 2.15), (0, 2.15)])
    cara = [(16.1, 1.85), (16.9, 1.35), (17.4, .5), (16.75, -.9), (16.15, -2.1), (15.3, -.9), (14.4, .4), (15, 1.35)]
    for z in (1, -1):                                # el hueco de la cara, por los dos lados
        m.guion[-1] += " | cut(" + en_loft([[(16 + (x - 16) * e, y * e, z * h) for x, y in cara] for e, h in ((.75, 1.1), (1, 2.2), (1.1, 3))]) + ")"


RECETAS = dict(AD_AGUIJON=aguijon, AD_ESTILETE=estilete, AD_KRIS=kris, AD_SUSURRO=susurro, AD_DAMA=dama, AD_ROPERA=ropera, AD_SAQUEADORA=saqueadora,
               AD_INSACIABLE=insaciable, AD_DRAGON=dragon, AD_GEMELA=gemela, AD_SOL=sol, AD_LUNA=luna, AD_CUERVO=cuervo, AD_TORBELLINO=torbellino,
               AD_MENGUANTE=menguante, AD_FILO=filo)


# ---------------------------------------------------------------- de la receta a la malla

def con_bob(m):
    """Escribe bob/AD_X.pipe y devuelve la union y las piezas sueltas: (triangulos nx3x3, {pieza: triangulos}).

    La union deja agujas finisimas donde se cruzan las piezas; decimate las quita sin abrir la malla.
    """
    nombres = [g.split(" =")[0] for g in m.guion]
    pipe, stl, obj = BOB / f"{m.nombre}.pipe", BOB / "_union.stl", BOB / "_piezas.obj"
    pipe.write_text("# Lo escribe modelos_bob.py; en cm. h: hojas, p: lo demas.\n" + "\n".join(m.guion) + f"\narma = ({' + '.join(nombres)}) | decimate(faces=1600) | decimate(ratio=.8)\n", encoding="ascii")
    for extra in (["--out", stl.name], ["--scene", "--out", obj.name]):
        r = subprocess.run([str(BOB / "bob.exe"), "eval", "--json", *extra, pipe.name], cwd=BOB, capture_output=True, text=True)
        if r.returncode:
            raise SystemExit(f"{m.nombre}: {r.stdout}{r.stderr}")
    union = np.frombuffer(stl.read_bytes()[84:], np.dtype([("n", "<3f4"), ("p", "<9f4"), ("x", "<u2")]))["p"].reshape(-1, 3, 3).astype("f8")
    v, piezas = [], {}
    for linea in obj.read_text().splitlines():
        a, *r = linea.split() or [""]
        if a == "o":
            actual = piezas.setdefault(r[0], [])
        elif a == "v":
            v.append([float(x) for x in r[:3]])
        elif a == "f":
            i = [int(x.split("/")[0]) - 1 for x in r]
            actual += [(i[0], b, c) for b, c in zip(i[1:], i[2:])]
    stl.unlink(), obj.unlink()
    return union, {n: np.array(v)[np.array(piezas[n])] for n in nombres}


def normales(p):
    n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)


def grupos(v, f, piezas):
    """Grupo de suavizado (un bit) de cada cara y la pieza de la que sale: aristas vivas en filos, lomos y uniones; lo redondo, seguido."""
    n, c = normales(v[f]), v[f].mean(1)
    mejor, de = np.full(len(f), 1e9), [""] * len(f)
    for nombre, t in piezas.items():                 # de que pieza sale cada cara: la que tiene un triangulo justo ahi
        nt, base = normales(t), np.stack((t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), 2)
        d = c[:, None] - t[:, 0]
        plano = abs((d * nt).sum(2))
        uv = np.einsum("tij,ftj->fti", np.linalg.pinv(base), d)
        fuera = np.maximum(0, np.maximum(-uv.min(2), uv.sum(2) - 1))
        nota = (plano + fuera * np.linalg.norm(base, axis=1).max(1) + .1 * (1 - n @ nt.T)).min(1)
        for i in np.where(nota < mejor)[0]:
            mejor[i], de[i] = nota[i], nombre
    clave = [(p, *((n[i, 2] > 0, n[i, 1] > 0, abs(n[i, 2]) < .4) if p[0] == "h" else ())) for i, p in enumerate(de)]
    padre = list(range(len(f)))

    def raiz(i):
        while padre[i] != i:
            i = padre[i]
        return i
    lado = {(t[i], t[(i + 1) % 3]): k for k, t in enumerate(f.tolist()) for i in range(3)}
    for (a, b), i in lado.items():
        j = lado.get((b, a))
        if j is not None and clave[i] == clave[j] and (de[i][0] == "h" or n[i] @ n[j] > math.cos(math.radians(52))):
            padre[raiz(i)] = raiz(j)
    isla = [raiz(i) for i in range(len(f))]
    en_vertice = {}
    for i, t in zip(isla, f.tolist()):
        for a in t:
            en_vertice.setdefault(a, set()).add(i)
    vecinas = {}
    for s in en_vertice.values():
        for i in s:
            vecinas.setdefault(i, set()).update(s - {i})
    bit = {}
    for i in sorted(vecinas, key=lambda i: -len(vecinas[i])):
        bit[i] = next(b for b in range(31) if b not in {bit.get(j) for j in vecinas[i]})
    return [1 << bit[i] for i in isla], de


def caja(m):
    """Recuadro de la pintura que ocupa la textura y su escala: (x0, y0, escala x, escala y)."""
    f, c = np.where(m.alfa)
    alto = MEDIDAS[m.nombre][3]
    return c.min(), f.min(), (1024 - 2 * MARGEN) / np.ptp(c), (alto - 2 * MARGEN) / np.ptp(f)


def coordenadas(m, xy):
    """uv de cada punto (x, y) de la pintura, metida unos pixeles hacia dentro del arma para que los cantos no pillen el borde."""
    p = m.px(xy)
    sale, falta = p.copy(), np.ones(len(p), bool)
    encoge = lambda a: a & np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1)
    a = np.pad(m.alfa, 1)
    capas = [a]
    for _ in range(9):
        capas.append(encoge(capas[-1]))
    for borde in (8, 5, 3, 1, 0):
        a = capas[borde]
        q = np.argwhere(a & ~capas[borde + 1])[:, ::-1] - 1.0
        for i in np.where(falta)[0]:
            c, f = np.clip(np.round(p[i]).astype(int) + 1, 0, (a.shape[1] - 1, a.shape[0] - 1))
            d = np.linalg.norm(q - p[i], axis=1)
            if a[f, c] or d.min() < (borde + 5 if borde else 1e9):
                falta[i] = False
                if not a[f, c]:
                    sale[i] = q[d.argmin()]
    x0, y0, ex, ey = caja(m)
    return np.stack(((MARGEN + (sale[:, 0] - x0) * ex) / 1024, (MARGEN + (sale[:, 1] - y0) * ey) / MEDIDAS[m.nombre][3]), 1)


def genera(nombre):
    m = Arma(nombre)
    RECETAS[nombre](m)
    union, piezas = con_bob(m)
    v, f = np.unique(union.reshape(-1, 3).round(4), axis=0, return_inverse=True)
    f = f.reshape(-1, 3)
    g, de = grupos(v, f, piezas)
    uv, fuv = np.unique(np.concatenate([m.uvs[n](v[t]) for n, t in zip(de, f)]).round(4), axis=0, return_inverse=True)
    uv, fuv = coordenadas(m, uv), fuv.reshape(-1, 3)
    v = v + (*MEDIDAS[nombre][4:], 0)
    lineas = ["# %s: x a lo largo (punta en -x), y ancho, z grueso, en cm; la v se mide desde arriba" % nombre]
    lineas += ["v %.4f %.4f %.4f" % tuple(p) for p in v] + ["vt %.5f %.5f" % tuple(p) for p in uv]
    for bit in sorted(set(g)):
        lineas += [f"s {bit}"] + ["f " + " ".join(f"{i + 1}/{j + 1}" for i, j in zip(t, tt)) for t, tt, b in zip(f, fuv, g) if b == bit]
    (BOB / f"{nombre}.obj").write_text("\n".join(lineas) + "\n", encoding="ascii")


def carga(nombre):
    m, v, uv, g = modelos.Malla(), [], [], 1
    for linea in (BOB / f"{nombre}.obj").read_text(encoding="ascii").splitlines():
        a, *r = linea.split()
        if a == "v":
            v.append(tuple(map(float, r)))
        elif a == "vt":
            uv.append(tuple(map(float, r)))
        elif a == "s":
            g = int(r[0])
        elif a == "f":
            i = [[int(k) - 1 for k in x.split("/")] for x in r]
            m.t.append((nombre + ".TGA", tuple(v[j] for j, _ in i), tuple(uv[j] for _, j in i), g))
    return m


ARMAS = {n: partial(carga, n) for n in RECETAS}


def pinta(nombre):
    """La pintura encajada en su textura, con los colores del borde corridos 16 pixeles hacia el fondo y lo demas de color medio."""
    m = Arma(nombre)
    x0, y0, ex, ey = caja(m)
    ancho, alto = 1024, MEDIDAS[nombre][3]
    im = Image.open(AQUI / "imagenes" / "recortadas" / f"{nombre}.png").transform(
        (ancho * 2, alto * 2), Image.AFFINE, (.5 / ex, 0, x0 - MARGEN / ex, 0, .5 / ey, y0 - MARGEN / ey), Image.BICUBIC).resize((ancho, alto), Image.BOX)
    p = np.asarray(im, "f4")
    a = np.pad(p[..., 3] > 220, 1)
    a = (a & np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1))[1:-1, 1:-1].astype("f4")      # sin el pixel del borde, que trae reflejo del fondo
    r, g, b = np.moveaxis(p[..., :3], 2, 0)
    if nombre not in ("AD_AGUIJON", "AD_TORBELLINO"):                                       # solo esas dos llevan verde; en las demas es resto del recorte
        g = np.minimum(g, np.maximum(r, b))
    if nombre in ("AD_ROPERA", "AD_DRAGON", "AD_SAQUEADORA", "AD_KRIS"):                    # brillos rosados del fondo en laton y hueso: a tostado
        rosa = np.clip((r / (g + 1) - 1.05) * 10, 0, 1) * np.clip((1.9 - r / (g + 1)) * 5, 0, 1) * np.clip((r - 90) / 50, 0, 1)
        b = b - rosa * np.maximum(0, b - .7 * g)
    c = np.stack((r, g, b), 2) * a[..., None]
    media = c.sum((0, 1)) / a.sum()
    for _ in range(16):
        suma, n = np.zeros_like(c), np.zeros_like(a)
        for d in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            suma += np.roll(c, d, (0, 1))
            n += np.roll(a, d, (0, 1))
        nuevo = (a == 0) & (n > 0)
        c[nuevo], a[nuevo] = suma[nuevo] / n[nuevo][:, None], 1
    c[a == 0] = media
    c = 255 * (np.clip(c, 0, 255) / 255) ** ACLARA
    return Image.fromarray(c.round().astype("u1"), "RGB")


def pintar():
    return {n: pinta(n) for n in RECETAS}


def comprueba(nombre):
    """Lo que tiene que cumplir cada malla; devuelve la linea del informe."""
    t = ARMAS[nombre]().t
    p = np.array([q for _, q, _, _ in t])
    ids = {}
    f = [[ids.setdefault(q, len(ids)) for q in c] for _, c, _, _ in t]
    lados = {}
    for c in f:
        for a, b in zip(c, c[1:] + c[:1]):
            lados[a, b] = lados.get((a, b), 0) + 1
    abiertos = [e for e, n in lados.items() if lados.get(e[::-1], 0) != n]
    area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) / 2
    volumen = np.einsum("ij,ij->i", p[:, 0], np.cross(p[:, 1], p[:, 2])).sum() / 6
    m = Arma(nombre)
    x0, y0, ex, ey = caja(m)
    uv = np.array([q for _, _, q, _ in t]).reshape(-1, 2) * (1024, MEDIDAS[nombre][3])
    c, fila = np.round(np.stack(((uv[:, 0] - MARGEN) / ex + x0, (uv[:, 1] - MARGEN) / ey + y0))).astype(int)
    largo = MEDIDAS[nombre][1] - MEDIDAS[nombre][0]
    mide = np.ptp(p.reshape(-1, 3), axis=0)
    toca = list(range(len(ids)))
    while any(toca[a] != toca[b] for a, b in lados):
        for a, b in lados:
            toca[a] = toca[b] = min(toca[a], toca[b])
    malo = [txt for mal, txt in ((abiertos, f"abierta en {len(abiertos)} lados"), (not 300 <= len(t) <= 1500, "triangulos"), (area.min() < 1e-5, "caras sin area"),
                                 (len({tuple(sorted(c)) for c in f}) < len(f), "caras repetidas"), (volumen <= 0, "del reves"), (len(set(toca)) > 1, f"{len(set(toca))} trozos sueltos"),
                                 (abs(mide[0] - largo) > .6, f"largo {mide[0]:.1f}, no {largo:.1f}"), (not m.alfa[fila, c].all(), "uv fuera del arma")) if mal]
    return f"{nombre:14} {len(t):5} triangulos  {mide[0]:6.1f} x {mide[1]:5.1f} x {mide[2]:4.1f} cm  {'MAL: ' + ', '.join(malo) if malo else 'bien'}"


def vistas(nombre, textura):
    """De lado, de tres cuartos y casi de canto."""
    t, atlas = ARMAS[nombre]().t, {nombre + ".TGA": np.asarray(textura.resize((1024, 1024)), "f4")}
    s, c = math.sin(.7), math.cos(.7)
    gira = [(x, tuple((q[0] * c + q[2] * s, q[1], q[2] * c - q[0] * s) for q in p), uv, g) for x, p, uv, g in t]
    return [Image.fromarray(modelos.dibujar(a, atlas, 760, 230, giro)) for a, giro in ((t, 0), (gira, .45), (t, 1.35))]


if __name__ == "__main__":
    for n in sys.argv[1:] or RECETAS:
        genera(n)
    lamina, malas = Image.new("RGB", (760 * 3, 230 * len(RECETAS))), []
    for i, n in enumerate(RECETAS):
        texto = comprueba(n)
        print(texto)
        malas += [n] * ("MAL" in texto)
        for j, v in enumerate(vistas(n, pinta(n))):
            lamina.paste(v, (760 * j, 230 * i))
        ImageDraw.Draw(lamina).text((8, 230 * i + 6), texto, fill=(255, 255, 255))
    lamina.save(BOB / "lamina3d.png")
    sys.exit(f"Hay que mirar: {', '.join(malas)}" if malas else 0)
