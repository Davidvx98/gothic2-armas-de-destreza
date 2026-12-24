"""Estilos de combate nuevos a partir de las animaciones de una mano del juego.

AD_DAGA0..2: los golpes de una mano, mas rapidos. AD_DOBLE0..2: todo lo de una mano con el brazo izquierdo reflejado del derecho,
para luchar con dos hojas. El numero es el nivel de una mano del heroe (novato, luchador, maestro).
No copia ningun archivo del juego al proyecto: los lee de la instalacion cada vez que se construye el paquete.
"""
import struct

import numpy as np

VELOCIDAD_DAGA = 1.3
RETRASO = 5                                          # cuadros que tarda la hoja izquierda en seguir a la derecha
MEDIO, ESCALA = 32767, 2.1 / 65535                   # asi guarda el motor los giros
CARPETA = "_WORK/DATA/ANIMS/_COMPILED/"


def trozos(b):
    i = 0
    while i + 6 <= len(b):
        t, n = struct.unpack_from("<HI", b, i)
        yield t, b[i + 6:i + 6 + n]
        i += 6 + n


def pega(lista):
    return b"".join(struct.pack("<HI", t, len(c)) + c for t, c in lista)


def esqueleto(mdh):
    c = dict(trozos(mdh))[0xD100]
    n, o, nodos = struct.unpack_from("<H", c, 4)[0], 6, []
    for _ in range(n):
        e = c.index(b"\n", o)
        nombre, padre = c[o:e].decode(), struct.unpack_from("<h", c, e + 1)[0]
        nodos.append((nombre, padre, np.frombuffer(c, "<f4", 16, e + 3).reshape(4, 4).astype("f8")))
        o = e + 3 + 64
    return nodos


def a_matriz(q):
    x, y, z, w = np.moveaxis(-q, -1, 0) * np.array((1, 1, 1, -1)).reshape((4,) + (1,) * (q.ndim - 1))     # el motor guarda el giro inverso
    return np.stack((np.stack((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)), -1),
                     np.stack((2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)), -1),
                     np.stack((2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)), -1)), -2)


class Man:
    def __init__(self, b):
        self.trozos = list(trozos(b))
        d = dict(self.trozos)
        self.cab = d[0xA020]
        e = self.cab.index(b"\n", 2)
        self.pos = e + 1
        self.capa, self.cuadros, self.n, self.fps, _, self.minimo, self.paso = struct.unpack_from("<3I4f", self.cab, e + 1)
        c = d[0xA090]
        self.suma, self.nodos = c[:4], list(struct.unpack_from(f"<{self.n}I", c, 4))
        s = np.frombuffer(c, "<u2", self.cuadros * self.n * 6, 4 + 4 * self.n).reshape(self.cuadros, self.n, 6)
        self.muestras = s.copy()

    def giros(self, k):
        v = (self.muestras[:, k, :3].astype("f8") - MEDIO) * ESCALA
        n2 = (v * v).sum(-1)
        w = np.sqrt(np.clip(1 - n2, 0, None))
        q = np.concatenate((v, w[:, None]), 1)
        return q / np.linalg.norm(q, axis=1)[:, None]

    def lugar(self, k):
        return self.muestras[0, k, 3:] * self.paso + self.minimo

    def bytes(self, fps=None):
        cab = bytearray(self.cab)
        if fps:
            struct.pack_into("<2f", cab, self.pos + 12, fps, fps)
        datos = self.suma + struct.pack(f"<{self.n}I", *self.nodos) + self.muestras.tobytes()
        return pega([(t, bytes(cab) if t == 0xA020 else datos if t == 0xA090 else c) for t, c in self.trozos])


BRAZO = ("CLAVICLE", "UPPERARM", "FOREARM", "HAND")


def reflejar(man, numero, retraso, vuelta):
    """El brazo izquierdo repite al derecho, reflejado. numero: {nodo: indice}; vuelta: la animacion es un ciclo.

    En este esqueleto los dos brazos son simetricos respecto al eje y, y reflejar un giro (x, y, z, w) es (-x, y, -z, w).
    """
    pares = [(man.nodos.index(numero[f"BIP01 R {b}"]), man.nodos.index(numero[f"BIP01 L {b}"])) for b in BRAZO]
    t = np.arange(man.cuadros)
    t = (t - retraso) % man.cuadros if vuelta else np.maximum(t - retraso, 0)
    for d, i in pares:
        q = man.muestras[t, d, :3].astype("i4")
        q[:, (0, 2)] = np.clip(2 * MEDIO - q[:, (0, 2)], 0, 65535)
        man.muestras[:, i, :3] = q


ANI, ALIAS, MEZCLA = 0xF520, 0xF530, 0xF540          # una animacion con su archivo, otro nombre de una, y un paso suave entre dos


def entradas(msb):
    """{nombre: (tipo, trozos)} de un .MSB, con sus sucesos (sonidos, momentos del golpe...)."""
    out, actual = {}, None
    for t, c in trozos(msb):
        if t in (ANI, ALIAS, MEZCLA):
            actual = out.setdefault(c[:c.index(b"\n")].decode().upper(), (t, []))[1]
            actual.append((t, c))
        elif 0xF5A0 <= t <= 0xF5AF and actual is not None:
            actual.append((t, c))
        elif 0xF5F0 <= t or t < 0xF500:
            actual = None
    return out


def apunta_a(c):
    """De que animacion es otro nombre un ALIAS: nombre, capa (4), siguiente, mezclas (8), marcas, destino, sentido."""
    i = c.index(b"\n") + 5
    i = c.index(b"\n", i) + 9
    i = c.index(b"\n", i) + 1
    return c[i:c.index(b"\n", i)].decode().upper()


def construir(lee):
    """lee(nombre) da un archivo compilado de animacion del juego. Devuelve {ruta: bytes}."""
    mdh = lee("HUMANS.MDH")
    numero = {n: i for i, (n, _, _) in enumerate(esqueleto(mdh))}
    humanos = {n: e for n, e in entradas(lee("HUMANS.MSB")).items() if "1H" in n}
    out = {}
    for nivel in range(3):
        origen = {n: ("HUMANS", e) for n, e in humanos.items()}
        plantilla = lee(f"HUMANS_1HST{max(nivel, 1)}.MSB")
        if nivel:
            origen |= {n: (f"HUMANS_1HST{nivel}", e) for n, e in entradas(plantilla).items()}
        # un nombre que apunta a una animacion que no esta en el mismo archivo para el juego en seco
        while sobra := [n for n, (_, (t, p)) in origen.items() if t == ALIAS and apunta_a(p[0][1]) not in origen]:
            for n in sobra:
                del origen[n]
        lista = list(trozos(plantilla))
        corte = next(i for i, (t, _) in enumerate(lista) if t == ANI)
        cierre = [x for x in lista if x[0] in (0xF5FF, 0xF2FF, 0xFFFF)]
        for estilo, elegidas in (("DAGA", [n for n in origen if "1HATTACK" in n and origen[n][1][0] == ANI]), ("DOBLE", list(origen))):
            nombre, cuerpo = f"AD_{estilo}{nivel}", []
            for n in elegidas:
                de, (tipo, partes) = origen[n]
                if tipo == ANI:
                    man = Man(lee(f"{de}-{n}.MAN"))
                    fps = None
                    if estilo == "DAGA":
                        fps = man.fps * VELOCIDAD_DAGA
                        c = partes[0][1]             # ... cuadros por segundo, velocidad y mezcla al final
                        partes = [(ANI, c[:-12] + struct.pack("<f", fps) + c[-8:]), *partes[1:]]
                    elif all(numero[f"BIP01 {l} {b}"] in man.nodos for l in "LR" for b in BRAZO):
                        reflejar(man, numero, RETRASO if "ATTACK" in n else 0, n.startswith("S_") and "ATTACK" not in n)
                    out[f"{CARPETA}{nombre}-{n}.MAN"] = man.bytes(fps)
                cuerpo += partes
            out[f"{CARPETA}{nombre}.MSB"] = pega(lista[:corte] + cuerpo + cierre)
            out[f"{CARPETA}{nombre}.MDH"] = mdh
    return out


def colocar_izquierda(lee):
    """Las dos matrices 4x4 que llevan una hoja (en ejes del motor) a la mano izquierda y a la cadera derecha, reflejando a la otra."""
    nodos = esqueleto(lee("HUMANS.MDH"))
    num = {n: i for i, (n, _, _) in enumerate(nodos)}
    man = Man(lee("HUMANS-S_1HRUN.MAN"))

    def animado(n):                                  # las animaciones recolocan la mano y la vaina: manda lo que dicen ellas
        k, m = man.nodos.index(num[n]), np.eye(4)
        m[:3, :3], m[:3, 3] = a_matriz(man.giros(k))[0], man.lugar(k)
        return m
    S = np.diag((1.0, -1.0, 1.0, 1.0))
    quieto = lambda n: nodos[num[n]][2]
    mano = np.linalg.inv(quieto("ZS_LEFTHAND")) @ S @ animado("ZS_RIGHTHAND")
    return mano, S @ animado("ZS_SWORD")             # cuelga del mismo hueso que la vaina, BIP01 SPINE: ahi no hay mas que reflejar
