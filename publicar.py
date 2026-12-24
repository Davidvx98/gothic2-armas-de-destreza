"""Sube el mod al Workshop, con Steam abierto y el acuerdo del Workshop aceptado.

    python publicar.py              lo publica por primera vez, OCULTO; se hace visible desde su pagina
    python publicar.py <numero>     actualiza ese mod con lo que haya en Content/

La descripcion sale de workshop.txt. El programa de Steam no deja cambiarla despues: eso lo hace describir.ps1, o tu en la pagina.
"""
import os
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent
JUEGO = Path(os.environ.get("GOTHIC2", "D:/SteamLibrary/steamapps/common/Gothic II"))


def utf8(t):
    """El programa recibe el texto en la pagina de codigos de Windows y se lo pasa a Steam sin convertir: le damos ya los bytes de UTF-8."""
    return "".join(bytes([b]).decode("cp1252") if b not in b"\x81\x8d\x8f\x90\x9d" else chr(b) for b in t.encode("utf-8"))


orden = [str(JUEGO / "launcher/GothicSteamWorkshopUploader.exe"), "update" if sys.argv[1:] else "publish", "--game=g2",
         "--tags=Standalone,English,German,French,Italian,Polish,Czech,Russian,Spanish,Hungarian,Romanian,Ukrainian", f"--content={RAIZ / 'Content'}", f"--preview={RAIZ / 'preview.jpg'}", f"--modinilanguages={RAIZ / 'idiomas.yaml'}"]
if sys.argv[1:]:
    orden += [f"--mod={int(sys.argv[1])}", "--changenote=" + utf8((RAIZ / "cambios.txt").read_text("utf-8").strip())]
else:
    orden += ["--title=Armas de Destreza / Dexterity Weapons", "--description=" + utf8((RAIZ / "workshop.txt").read_text("utf-8").strip())]
sys.exit(subprocess.run(orden, cwd=JUEGO / "launcher").returncode)
