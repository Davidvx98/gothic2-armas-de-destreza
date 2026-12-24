"""Prueba el mod en una copia del juego, en un escritorio oculto y sin sonido.

    python probar.py <copia> <guion.d> <segundos> [capturas...]     p. ej.  python probar.py g2 golpes.d 60
    K="NOMBRE=valor ..." cambia constantes del guion

Mete en la copia el paquete ya construido y otro parche, ArmasPrueba, con el guion: una funcion Patch_AP_Paso (n) que se llama cada segundo
de partida. Escribe lo que el guion diga con Patch_AP_Di (texto) y los errores del juego. INI=<otro.ini de system/> para empezar en otro mundo; PAQUETE=<otro .vdf del mod>.
PARTIDA=puerto: empieza en la partida guardada pruebas/partidas/puerto (Khorinis de madrugada, junto a Lares, con los saludos pasados y el
cuaderno leido). Se rehace con el guion puerto.d y GUARDAR=puerto, y hay que hacerlo si cambian los scripts del mod.
IDIOMA=ru: con MOD, en ese idioma (por defecto, es).
MOD=1: prueba el mod independiente (lo compila entero, 25 s mas) en una copia limpia. Sin MOD entra con Ninja, y la copia necesita Ninja.dll, BugslayerUtil*.dll y Toolkit.vdf (del Workshop) y Gothic.ini en ventana.
"""
import os
import re
import shutil
import sys
import time
from pathlib import Path

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parent))
sys.dont_write_bytecode = True
import construir

BASE = """
var int Patch_AP_N;
func void Patch_AP_Di (var string s) { MEM_SendToSpy (zERR_TYPE_WARN, ConcatStrings ("AP| ", s)); };
func void Patch_AP_DiN (var string s, var int n) { s = ConcatStrings (s, " "); Patch_AP_Di (ConcatStrings (s, IntToString (n))); };
%s
func void Patch_AP_Reloj () { Patch_AP_N += 1; Patch_AP_Paso (Patch_AP_N); };
func void Patch_AP_Iniciar () { FF_ApplyOnceExtGT (Patch_AP_Reloj, 1000, -1); Patch_AP_N = 0; Patch_AP_Di ("INICIO"); };
"""
NINJA = "func void Ninja_ArmasPrueba_Init () { LeGo_MergeFlags (AD_LEGO); Patch_AP_Iniciar (); };\n"
copia, guion, seg, caps = Path(sys.argv[1]).resolve(), Path(sys.argv[2]), sys.argv[3], sys.argv[4:]
cuerpo = guion.read_text("utf-8")
for k, v in (x.split("=") for x in os.environ.get("K", "").split()):
    cuerpo, veces = re.subn(rf"(const int {k}\s*=\s*)\d+", rf"\g<1>{v}", cuerpo)
    assert veces == 1, k
texto = BASE % cuerpo
como_script = lambda t: t.replace("\n", "\r\n").encode("cp1252")
ini = os.environ.get("INI", "GothicGame.ini")
if "MOD" in os.environ:                              # el mod de verdad, compilado con el guion dentro y puesto como lo pone el launcher
    idioma = os.environ.get("IDIOMA", "es")
    construir.hacer_mod(copia, copia / "mod", construir.recursos(construir.animaciones_del_juego()), [idioma], texto.replace("\n", "\r\n").encode("ascii", "replace"))
    for f in (copia / "Data").glob("ArmasDestreza*.mod"):
        f.unlink()
    for f in (copia / "mod/Data/ModVDF").iterdir():
        f.replace(copia / "Data" / f.name)
    ini = construir.ini_de(idioma)
    (copia / "system" / ini).write_bytes((copia / "mod/System" / ini).read_bytes())
else:
    construir.pedir_turno()
    paquete = Path(os.environ.get("PAQUETE", construir.SALIDA))
    (copia / "Data" / construir.SALIDA.name).write_bytes(paquete.read_bytes())
    time.sleep(2)                                    # el de prueba tiene que ser mas nuevo: Ninja los ordena por fecha
    construir.crear_vdf(copia / "Data/ArmasPrueba.vdf", {"NINJA/ArmasPrueba/Content_G2.src": b"Ikarus\r\nLeGo\r\nprueba.d\r\n", "NINJA/ArmasPrueba/prueba.d": como_script(texto + NINJA)}, "prueba")
log = AQUI / f"{guion.stem}_{copia.name}.log"
ranura = copia / ("saves_" + ini[:-4].lower() if "MOD" in os.environ else "Saves") / "savegame15"
if "PARTIDA" in os.environ:
    shutil.copytree(AQUI / "partidas" / os.environ["PARTIDA"], ranura, dirs_exist_ok=True)
    os.environ["CARGA"] = "7"
entorno = {"CAP": " ".join(caps), "SILENCIO": "60"}
oculto = [] if "VENTANA" in os.environ else [sys.executable, "-I", str(AQUI / "oculto.py"), "ad_" + copia.name]     # VENTANA=1: a la vista, con la tarjeta grafica
orden = [*oculto, sys.executable, "-I", str(AQUI / "rapido.py"), str(copia), str(log), seg, "-game:" + ini, "-nomenu", "-zlog:9,s"]
r = construir.jugar(orden, log, entorno)
if "GUARDAR" in os.environ:
    shutil.copytree(ranura, AQUI / "partidas" / os.environ["GUARDAR"], dirs_exist_ok=True)
lineas = log.read_text("utf-8", "replace").splitlines()
for l in lineas:
    if re.search(r"AP\||Fatal|Fault:|Callstack|UNHANDLED|ACCESS_VIOL|0 Q: .*(ERROR|Error|WARNING|Warnung|ILLEGAL)", l):
        print(re.sub(r" \.\.\.\. <.*", "", l)[:230])
print(r.stdout.strip().splitlines()[-1], "|", len(lineas), "lineas en", log.name, r.stderr[-300:])
