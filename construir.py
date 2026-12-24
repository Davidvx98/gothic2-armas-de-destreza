"""Construye el mod.

    python construir.py mod <copia> [xx] EL MOD, en todos los idiomas o solo en esos: compila los scripts del juego con Ikarus, LeGo y los nuestros en una copia de pruebas y
                                         deja en Content/ lo que se sube al Workshop. No necesita ningun otro mod.
    python construir.py                  el paquete de las pruebas rapidas (pruebas/ArmasDestreza.vdf), que entra en el juego con Ninja
    python construir.py mallas <copia>   escribe las mallas en una copia del juego, para que el las compile (pruebas/mallas.d)
    python construir.py recoger <copia>  trae de esa copia las mallas compiladas a mallas/

La <copia> de "mod" es una copia limpia del juego: se le escriben encima los scripts. GOTHIC2=<carpeta del juego> si no esta en
D:/SteamLibrary: de ahi salen las animaciones de una mano que se transforman. Los scripts originales, de fuentes/scripts-xx.zip (ver fuentes/LEEME.md).
"""
import atexit
import io
import os
import re
import shutil
import struct
import subprocess
import sys
import time
import wave
import zipfile
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np

import animaciones
import letras
import modelos
import modelos_bob
import traducir

RAIZ = Path(__file__).resolve().parent
JUEGO = Path(os.environ.get("GOTHIC2", "D:/SteamLibrary/steamapps/common/Gothic II"))
NOMBRE = "ArmasDestreza"
SALIDA = RAIZ / "pruebas" / f"{NOMBRE}.vdf"
ESPANOL = "Armas de Destreza", "La campana de La Noche del Cuervo con quince armas nuevas para luchar con destreza"
INGLES = "Dexterity Weapons", "The Night of the Raven campaign with fifteen new weapons for dexterity fighters"
PAREJAS = "AD_GEMELA", "AD_LUNA", "AD_CUERVO"
CABECERA, ENTRADA, DIR, ULTIMA = 296, 80, 0x80000000, 0x40000000


def crear_vdf(destino, archivos, comentario):
    """archivos: {ruta dentro del vdf: bytes}."""
    arbol = {}
    for ruta, datos in archivos.items():
        *dirs, nombre = ruta.upper().split("/")
        nodo = arbol
        for d in dirs:
            nodo = nodo.setdefault(d, {})
        nodo[nombre] = datos
    bloques, primera, libre = [arbol], {id(arbol): 0}, len(arbol)
    for bloque in bloques:
        for nodo in bloque.values():
            if isinstance(nodo, dict):
                primera[id(nodo)] = libre
                libre += len(nodo)
                bloques.append(nodo)
    pos, entradas, cuerpo = CABECERA + libre * ENTRADA, [], []
    for bloque in bloques:
        for i, (nombre, nodo) in enumerate(bloque.items(), 1):
            fin = ULTIMA if i == len(bloque) else 0
            if isinstance(nodo, dict):
                campos = primera[id(nodo)], 0, DIR | fin, 0
            else:
                campos = pos, len(nodo), fin, 0x20
                cuerpo.append(nodo)
                pos += len(nodo)
            entradas.append(struct.pack("<64s4I", nombre.encode("ascii").ljust(64), *campos))
    t = time.localtime()
    fecha = (t.tm_year - 1980) << 25 | t.tm_mon << 21 | t.tm_mday << 16 | t.tm_hour << 11 | t.tm_min << 5 | t.tm_sec // 2
    cab = comentario.encode("ascii").ljust(256, b"\x1a") + b"PSVDSC_V2.00\n\r\n\r"
    cab += struct.pack("<6I", len(entradas), len(cuerpo), fecha, sum(map(len, cuerpo)), CABECERA, ENTRADA)
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(cab + b"".join(entradas) + b"".join(cuerpo))


def leer_vdf(ruta, vale=lambda n: True):
    with open(ruta, "rb") as f:
        f.seek(272)
        n, _, _, _, raiz, tam = struct.unpack("<6I", f.read(24))
        f.seek(raiz)
        tabla = [struct.unpack("<64s4I", f.read(tam)) for _ in range(n)]
        out = {}

        def bloque(i, pre=""):
            while True:
                nombre, a, largo, tipo, _ = tabla[i]
                nombre = pre + nombre.decode("latin1").rstrip()
                if tipo & DIR:
                    bloque(a, nombre + "/")
                elif vale(nombre):
                    f.seek(a)
                    out[nombre] = f.read(largo)
                if tipo & ULTIMA:
                    return
                i += 1
        bloque(0)
    return out


def animaciones_del_juego():
    todo = {}
    for v in ("Anims.vdf", "Anims_Addon.vdf"):       # la ampliacion manda
        todo |= {n.split("/")[-1].upper(): b for n, b in leer_vdf(JUEGO / "Data" / v, lambda n: "/HUMANS" in n.upper()).items()}
    return todo.__getitem__


def mallas(lee):
    """{nombre: Malla}: las armas y, de cada pareja, la segunda hoja colocada en la mano izquierda y en la cadera derecha."""
    out = {n: f() for n, f in modelos_bob.ARMAS.items()}
    for base in PAREJAS:
        for sitio, M in zip(("MANO", "CADERA"), animaciones.colocar_izquierda(lee)):
            m = modelos.Malla()

            def mueve(p, M=M):                       # de nuestros ejes a los del motor (y es el grueso, z el ancho) y vuelta
                x, y, z, _ = M @ np.array((p[0], p[2], p[1], 1))
                return np.array((x, z, y))
            m.une(out[base], mueve, espejo=True)
            out[f"{base}_{sitio}"] = m
    return out


TURNO = []


def pedir_turno():
    """Espera a que no haya otra partida de prueba de este mod. Se suelta al terminar el programa; si ya es nuestro, sigue."""
    turno = RAIZ / "pruebas/partida.lock"
    if TURNO:
        turno.touch()
        return
    while True:
        try:
            os.close(os.open(turno, os.O_CREAT | os.O_EXCL))
            break
        except FileExistsError:
            try:
                if time.time() - turno.stat().st_mtime > 240:        # restos de una prueba interrumpida
                    turno.unlink()
            except FileNotFoundError:
                pass
            time.sleep(1)
    TURNO.append(turno)
    atexit.register(lambda: turno.unlink(missing_ok=True))


def jugar(orden, log, entorno):
    """Lanza el juego y devuelve lo que escribe la orden. Si hay varias partidas abiertas (de otra sesion, por ejemplo) se cierra solo: insiste."""
    for _ in range(20):
        r = subprocess.run(orden, env=os.environ | entorno, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        if len(log.read_text("utf-8", "replace").splitlines()) > 5:
            break
        time.sleep(3)
    return r


def frases_nuevas():
    """[(nombre, frase en espanol)] de los dialogos nuevos"""
    return re.findall(r'AI_Output \(\w+, \w+, "(\w+_AD_\w+)"\);\s*//(.+)', (RAIZ / "scripts/AD_Historia.d").read_text("utf-8"))


def silencio(texto):
    """Un WAV mudo de lo que se tarda en leer la frase. Sin el, el juego deja cada una ocho segundos."""
    f = io.BytesIO()
    with wave.open(f, "wb") as w:
        w.setparams((1, 1, 8000, 0, "NONE", ""))
        w.writeframes(b"\x80" * int(8000 * (1.3 + 0.055 * len(texto))))
    return f.getvalue()


def subtitulos(codigo="es"):
    """La biblioteca de frases del juego (BIN_SAFE de ZenGin) con las de los dialogos nuevos: AI_Output (..., "DIA_..._AD_..."); //texto"""
    _, pagina, base, _ = traducir.IDIOMAS[codigo]
    d = traducir.cargar(codigo)
    with zipfile.ZipFile(RAIZ / f"fuentes/scripts-{base}.zip") as z:
        b = z.read(next(n for n in z.namelist() if n.lower().endswith("/ou.bin")))
    ini = b.index(b"\nEND\n") + 5
    version, objetos, claves = struct.unpack_from("<3I", b, ini)
    cuenta = b.index(b"\x12\0\0\0\0\x02", ini) + 6                     # NumOfItems
    frases = [(n, d[t.strip()]) for n, t in frases_nuevas()]
    assert version == 2 and b[claves - 5:claves] == b"\x01\x02\0[]" and objetos == 1 + 3 * int.from_bytes(b[cuenta:cuenta + 4], "little") and len(frases) == len(dict(frases)) > 0
    txt = lambda s: b"\x01" + struct.pack("<H", len(s.encode(pagina))) + s.encode(pagina)
    clave = lambda n: b"\x12" + struct.pack("<I", n)
    nuevas = b""
    for i, (nombre, texto) in enumerate(frases):
        n = objetos + 3 * i
        nuevas += txt(f"[% zCCSBlock 0 {n}]") + clave(1) + txt(nombre) + clave(2) + struct.pack("<Bi", 2, 1) + clave(3) + struct.pack("<Bf", 3, 0)
        nuevas += txt(f"[% zCCSAtomicBlock 0 {n + 1}]") + txt(f"[% oCMsgConversation:oCNpcMessage:zCEventMessage 0 {n + 2}]")
        nuevas += clave(4) + struct.pack("<BI", 0x11, 0) + clave(5) + txt(texto.strip()) + clave(6) + txt(nombre + ".WAV") + txt("[]") * 3
    cab = struct.pack("<3I", 2, objetos + 3 * len(frases), claves + len(nuevas))
    total = struct.pack("<I", (objetos - 1) // 3 + len(frases))
    return b[:ini] + cab + b[ini + 12:cuenta] + total + b[cuenta + 4:claves - 5] + nuevas + b[claves - 5:]


def recursos(lee, con_mallas=True):
    out = {f"_WORK/DATA/TEXTURES/_COMPILED/{n}-C.TEX": modelos.tex(im) for n, im in modelos_bob.pintar().items()} | animaciones.construir(lee)
    if con_mallas:
        out |= {f"_WORK/DATA/MESHES/_COMPILED/{f.name}": f.read_bytes() for f in sorted((RAIZ / "mallas").glob("*.MRM"))}
        pedidas = set(re.findall(r'"(AD_\w+)\.3DS"', (RAIZ / "scripts/AD_Armas.d").read_text("utf-8")))
        faltan = {n for n in pedidas if f"_WORK/DATA/MESHES/_COMPILED/{n}.MRM" not in out}
        assert not faltan, f"sin malla compilada: {sorted(faltan)}"
    return out


def compilar(copia, prueba=None, codigo="es"):
    """El GOTHIC.DAT del juego entero con lo nuestro dentro (y el guion de una prueba, si lo hay). Devuelve sus bytes."""
    raiz = copia / "_work/Data/Scripts"
    contenido = raiz / "Content"
    with zipfile.ZipFile(RAIZ / f"fuentes/scripts-{traducir.IDIOMAS[codigo][2]}.zip") as z:
        for n in z.namelist():
            k = n.lower().find("/_work/data/scripts/")
            if k > 0 and not n.endswith("/") and "_compiled" not in n:
                f = copia / n[k + 1:]
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_bytes(z.read(n))
    for lib in ("Ikarus", "LeGo"):
        for f in (RAIZ / "fuentes" / lib).rglob("*"):
            if f.suffix.lower() in (".d", ".src"):
                d = contenido / lib / f.relative_to(RAIZ / "fuentes" / lib)
                d.parent.mkdir(parents=True, exist_ok=True)
                d.write_bytes(f.read_bytes())
    nuestros = {n: b for n, b in traducir.traducidos(codigo).items() if n not in ("Content_G2.src", "AD_Ninja.d")}

    def cambia(ruta, antes, despues):
        t = ruta.read_bytes().decode("latin1")
        assert t.count(antes) == 1, (ruta.name, antes, t.count(antes))
        ruta.write_bytes(t.replace(antes, despues).encode("latin1"))
    orden = [l.split("\\")[-1] for l in (RAIZ / "scripts/Content_G2.src").read_text("utf-8").split() if l in nuestros]
    assert set(orden) == set(nuestros), "Content_G2.src no nombra todos los scripts"
    if prueba:
        nuestros["prueba.d"] = prueba
        orden.append("prueba.d")
    (contenido / NOMBRE).mkdir(exist_ok=True)
    for n, b in nuestros.items():
        (contenido / NOMBRE / n).write_bytes(b)
    cambia(contenido / "Gothic.src", "STORY\\B_Story\\C_NpcIsInQuarter.d", "Ikarus\\Ikarus_G2.src\r\nLeGo\\Header_G2.src\r\n\r\nSTORY\\B_Story\\C_NpcIsInQuarter.d")
    cambia(contenido / "Gothic.src", "STORY\\Startup.d", "".join(f"{NOMBRE}\\{n}\r\n" for n in orden) + "STORY\\Startup.d")
    ini = contenido / "Story/Startup.d"
    t, veces = re.subn(rb"(func void INIT_GLOBAL\(\)\s*\{.*?Game_InitGerman\(\);)", rb"\1\r\n\tLeGo_Init (AD_LEGO);\r\n\tPatch_AD_Iniciar ();", ini.read_bytes(), count=1, flags=re.S)
    assert veces == 1, "no encuentro INIT_GLOBAL en Startup.d"
    ini.write_bytes(t.replace(b"Patch_AD_Iniciar ();", b"Patch_AD_Iniciar ();\r\n\tPatch_AP_Iniciar ();") if prueba else t)
    dat = raiz / "_compiled/GOTHIC.DAT"
    pedir_turno()
    hora, log = time.time(), RAIZ / "pruebas/compilar.log"
    orden = [sys.executable, "-I", str(RAIZ / "pruebas/oculto.py"), "ad_compila", sys.executable, "-I", str(RAIZ / "pruebas/rapido.py"), str(copia), str(log), "60", "-game:GothicGame.ini", "-zreparse", "-zlog:9,s"]
    jugar(orden, log, {"HASTA": "FATAL !|(Loading|Saving) FIGHT.DAT"})
    for l in log.read_text("utf-8", "replace").splitlines():
        if "Fatal" in l:
            sys.exit("NO COMPILA: " + l)
    assert dat.stat().st_mtime > hora, "el juego no ha escrito GOTHIC.DAT; mira pruebas/compilar.log"
    return dat.read_bytes()


INI = """[INFO]
Title={titulo}
Description={descripcion}
Version=1.1

[FILES]
VDF={mods}
Game=Content\\Gothic
FightAI=Content\\Fight
Menu=System\\Menu
Camera=System\\Camera
Music=System\\Music
SoundEffects=System\\SFX
ParticleEffects=System\\ParticleFX
VisualEffects=System\\VisualFX
OutputUnits=AD_OU

[SETTINGS]
World=NewWorld\\NewWorld.zen
Player=PC_HERO

[OPTIONS]
force_subtitles=0
show_info=0
force_Parameters=

[OVERRIDES]
"""


def empaquetar(destino, archivos):
    destino, archivos = destino.resolve(), {n.upper(): b for n, b in archivos.items()}
    crear_vdf(destino, archivos, "Armas de Destreza (Gothic 2: La Noche del Cuervo)")
    assert leer_vdf(destino) == archivos, "el paquete no se relee igual"
    print(f"OK: {destino.name}, {len(archivos)} archivos, {destino.stat().st_size / 1e6:.1f} MB")


def hacer_mod(copia, destino, comun, codigos, prueba=None):
    """Un .mod comun, otro por idioma con sus textos, y las letras de los que no usan la pagina occidental. Y el .ini de cada idioma."""
    mods, ajustes = destino / "Data/ModVDF", destino / "System"
    shutil.rmtree(destino, ignore_errors=True)       # solo hay lo que escribe esta funcion
    ajustes.mkdir(parents=True)
    todas = [traducir.cargar(c) for c in codigos]
    mudas = {f"_WORK/DATA/SOUND/SPEECH/{n}.WAV": silencio(max((d[t.strip()] for d in todas), key=len)) for n, t in frases_nuevas()}
    empaquetar(mods / f"{NOMBRE}.mod", comun | mudas)
    for codigo in codigos:
        _, pagina, _, _ = traducir.IDIOMAS[codigo]
        lleva = [f"{NOMBRE}.mod", f"{NOMBRE}_{codigo}.mod"]
        empaquetar(mods / lleva[1], {"_WORK/DATA/SCRIPTS/_COMPILED/GOTHIC.DAT": compilar(copia.resolve(), prueba, codigo),
                                     "_WORK/DATA/SCRIPTS/CONTENT/CUTSCENE/AD_OU.BIN": subtitulos(codigo)})
        if pagina != "cp1252":
            lleva.append(f"{NOMBRE}_{pagina}.mod")
            if not (mods / lleva[2]).exists():
                empaquetar(mods / lleva[2], {f"_WORK/DATA/TEXTURES/_COMPILED/{n}": b for n, b in letras.fabricar(pagina).items()})
        titulo, descripcion = ESPANOL if codigo == "es" else INGLES
        (ajustes / ini_de(codigo)).write_text(INI.format(titulo=titulo, descripcion=descripcion, mods=" ".join(lleva)), "ascii")
    if not prueba:
        (RAIZ / "idiomas.yaml").write_text("".join(f"{s}: {ini_de(c)}\n" for c in codigos for s in traducir.IDIOMAS[c][0]), "ascii")


def ini_de(codigo):
    """El espanol conserva el nombre de la 1.0, y con el sus partidas guardadas"""
    return f"{NOMBRE}.ini" if codigo == "es" else f"{NOMBRE}_{codigo}.ini"


if __name__ == "__main__":
    lee = animaciones_del_juego()
    modo, copia = (sys.argv + ["", ""])[1], Path((sys.argv + ["", ""])[2])
    if modo == "mallas":
        destino = copia / "_work/Data/Meshes/Items"
        destino.mkdir(parents=True, exist_ok=True)
        for n, m in mallas(lee).items():
            (destino / f"{n}.3DS").write_bytes(modelos.en_3ds(m, n))
        for f in (copia / "_work/Data/Meshes/_compiled").glob("AD_*.MRM"):
            f.unlink()                               # las viejas; y el paquete va sin mallas, o el juego usaria esas
    if modo == "recoger":
        (RAIZ / "mallas").mkdir(exist_ok=True)
        for f in (copia / "_work/Data/Meshes/_compiled").glob("AD_*.MRM"):
            (RAIZ / "mallas" / f.name.upper()).write_bytes(f.read_bytes())
    todo = recursos(lee, modo != "mallas")
    if modo == "mod":
        hacer_mod(copia, RAIZ / "Content", todo, sys.argv[3:] or list(traducir.IDIOMAS))
    else:
        empaquetar(SALIDA, todo | {f"NINJA/{NOMBRE}/{n}": b for n, b in traducir.traducidos("es").items()})
