"""Los textos del mod en cada idioma. En scripts/ estan en espanol; idiomas/xx.json es {texto en espanol: traduccion}.

    python traducir.py pedir xx ...   se los encarga a Codex (Terra, xhigh) y escribe idiomas/xx.json
    python traducir.py revisar xx ... le pide una segunda lectura de corrector y ensena lo que cambia
    python traducir.py [xx ...]       comprueba que esten todos y que quepan en pantalla

La campana sale de fuentes/scripts-xx.zip, las versiones oficiales. No las hay en hungaro, rumano ni ucraniano: ahi va en ingles, y lo nuestro
en su idioma. El chino no cabe (la letra del juego admite 127 caracteres distintos aparte de los ingleses): le toca la version inglesa.
"""
import json
import os
import re
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent
CARPETA = RAIZ / "idiomas"
# codigo: (idiomas de Steam, pagina de codigos, de que idioma es la campana, su nombre para el encargo)
IDIOMAS = {"es": (("spanish", "latam"), "cp1252", "es", "español"), "en": (("english", "schinese", "tchinese"), "cp1252", "en", "inglés"),
           "de": (("german",), "cp1252", "de", "alemán"), "fr": (("french",), "cp1252", "fr", "francés"), "it": (("italian",), "cp1252", "it", "italiano"),
           "pl": (("polish",), "cp1250", "pl", "polaco"), "cs": (("czech",), "cp1250", "cs", "checo"), "ru": (("russian",), "cp1251", "ru", "ruso"),
           "hu": (("hungarian",), "cp1250", "en", "húngaro"), "ro": (("romanian",), "cp1250", "en", "rumano (con ş y ţ, con cedilla)"),
           "uk": (("ukrainian",), "cp1251", "en", "ucraniano")}
CADENA = re.compile(r'"([^"\n]*)"')
TECNICO = re.compile(r"[A-Z0-9_ ]+(\.3DS|\.MDS)?|%\)?|\$\w+|spellFX_\w+|(DIA|Patch|B)_\w+|\w+\.(tga|3ds)")
NOTAS = {
    "Entre tus cosas hay un cuaderno que no habías abierto.": "aviso en pantalla",
    "Dos hojas, nivel ": "opción de diálogo; sigue un número y después « (la segunda añade un »",
    " (la segunda añade un ": "va tras el número de nivel; sigue «30%)». «La segunda» es la segunda hoja",
    "Golpe mortal del Filo del asesino, del ": "opción de diálogo; queda «..., del 1% al 2%»",
    "% al ": "«del 1% al 2%»", "Dualista, nivel ": "aviso; sigue un número. Dualista: quien lucha con una hoja en cada mano",
    "Golpe mortal: ": "aviso; sigue «2%»", "Hace falta dualista de nivel ": "aviso; sigue un número y «. Lares enseña.»",
    ". Lares enseña.": "va tras un número", " monedas de oro": "va tras un número", " de 5 (usa las flechas)": "pie de página del cuaderno: «1 de 5 (usa las flechas)». Muy corto",
    "Cada enemigo que vences te da oro,": "sigue en la línea de debajo", "más cuanto más fuerte era.": "continúa la línea de arriba",
    "Doble hoja: hiere también a los enemigos": "sigue en la línea de debajo", "de alrededor, con la mitad del daño.": "continúa la línea de arriba",
    "Doble hoja: cada tercer golpe seguido": "sigue en la línea de debajo", "hace doble daño.": "continúa la línea de arriba",
    "Para cuando se me olvide": "título del cuaderno", "Ha ganado ya:": "sigue un número: el daño que ha ganado la espada",
    "Daño (más tu destreza):": "sigue un número", "El asesino silencioso": "título de una entrada del diario; máximo 28 letras",
    "Las Gemelas": "nombre de una pareja de dagas", "Segunda hoja": "nombre de objeto",
}


def limpio(texto):
    """Sin comentarios, salvo los que son la frase de un AI_Output."""
    return "\n".join(l if re.search(r'"\w+_AD_\w+"\);\s*//', l) else l.split("//")[0].rstrip() for l in texto.split("\n"))


def textos():
    """{texto en espanol: (de donde es, letras que caben)}, por orden."""
    out = {}
    for f in ("AD_Armas.d", "AD_Efectos.d", "AD_Estilo.d", "AD_Mundo.d", "AD_Lares.d", "AD_Historia.d"):
        for l in limpio((RAIZ / "scripts" / f).read_text("utf-8")).split("\n"):
            frase = re.search(r"AI_Output .*?//(.+)", l) if f == "AD_Historia.d" else None
            if frase:
                out.setdefault(frase[1].strip(), (f"frase de {re.search('DIA_([A-Za-z]+)_', l)[1] if '(self' in l else 'el protagonista'}", 125))
                continue
            for t in CADENA.findall(l):
                if t and not TECNICO.fullmatch(t):
                    que, cabe = ("párrafo del cuaderno", int(len(t) * 1.18)) if "Parrafo" in l else ("entrada del diario", 260) if "Apuntar (" in l or "LogEntry" in l else \
                        ("opción de diálogo", 60) if "description" in l and "DIA_" not in t and f != "AD_Armas.d" else ("ficha de arma", 58) if "TEXT[" in l else \
                        ("nombre de arma", 28) if re.search(r"\bname\b", l) else ("aviso", max(30, int(len(t) * 1.35)))
                    out.setdefault(t, (que, cabe))
    return out


def cargar(codigo):
    claves = textos()
    if codigo == "es":
        return {t: t for t in claves}
    d = json.loads((CARPETA / f"{codigo}.json").read_text("utf-8"))
    assert set(d) == set(claves), f"{codigo}: faltan {sorted(set(claves) - set(d))[:4]}, sobran {sorted(set(d) - set(claves))[:4]}"
    return d


def problemas(codigo, d):
    mal = []
    for t, (que, cabe) in textos().items():
        v = d.get(t, "")
        try:
            v.encode(IDIOMAS[codigo][1])
        except UnicodeEncodeError as e:
            mal.append((t, f"el carácter {v[e.start]!r} no existe en {IDIOMAS[codigo][1]}"))
        if not v.strip() or '"' in v or "\n" in v:
            mal.append((t, "vacío, o con comillas dobles o saltos de línea"))
        elif t.startswith(" ") != v.startswith(" ") or t.endswith(" ") != v.endswith(" "):
            mal.append((t, "tiene que conservar los espacios del principio y del final"))
        elif re.findall(r"\d+", t) != re.findall(r"\d+", v):
            mal.append((t, "tiene que llevar los mismos números, en el mismo orden"))
        elif len(v) > cabe:
            mal.append((t, f"tiene {len(v)} letras y caben {cabe}"))
    return mal


def traducidos(codigo):
    """{nombre: bytes} de scripts/ en ese idioma."""
    d, out = cargar(codigo), {}
    for f in sorted((RAIZ / "scripts").iterdir()):
        lineas = []
        for l in limpio(f.read_text("utf-8")).split("\n"):
            codigo_, _, frase = l.partition("//")
            codigo_ = CADENA.sub(lambda m: f'"{d.get(m[1], m[1])}"', codigo_)
            lineas.append(codigo_ + ("//" + d[frase.strip()] if frase else ""))
        out[f.name] = "\r\n".join(lineas).encode(IDIOMAS[codigo][1])
    return out


# ------------------------------------------------------------ el encargo
def paralelos(codigo):
    """Frases del juego en espanol y en ese idioma, para que use los nombres oficiales y las voces."""
    base = IDIOMAS[codigo][2]
    def lee(c):
        out = {}
        with zipfile.ZipFile(RAIZ / f"fuentes/scripts-{c}.zip") as z:
            for n in z.namelist():
                if re.search(r"/Dialoge/.*\.d$", n, re.I):
                    out |= {i: t.strip() for i, t in re.findall(r'AI_Output\s*\([^"]*"([^"]+)"\s*\);\s*//(.*)', z.read(n).decode(IDIOMAS[c][1], "replace"))}
        return out
    es, xx = lee("es"), lee(base)
    elegidas = []
    for termino in ("Campamento Nuevo", "campamento nuevo", "cofradía de ladrones", "la Barrera", "la barrera", "Valle de las Minas", "Khorinis", "Jharkendar", "alcantarillas", "bribones",
                    "mercenarios", "piratas", "Adanos", "destreza", "colonia", "golem", "paladines"):
        elegidas += [i for i, t in es.items() if termino in t and i in xx and 25 < len(t) < 130][:2]
    for quien in ("DIA_Lares_", "DIA_Cassia_", "DIA_Jesper_", "DIA_Ramirez_"):
        elegidas += [i for i, t in es.items() if i.startswith(quien) and "_15_" not in i and i in xx and 40 < len(t) < 120][:5]
    return "\n".join(f"- {es[i]}\n  = {xx[i]}" for i in dict.fromkeys(elegidas))


ESQUEMA = {"type": "object", "properties": {"textos": {"type": "array", "items": {"type": "object", "properties": {"n": {"type": "integer"}, "texto": {"type": "string"}},
           "required": ["n", "texto"], "additionalProperties": False}}}, "required": ["textos"], "additionalProperties": False}


def terra(orden, salida):
    """Se lo encarga a Codex y devuelve [{n, texto}]"""
    esquema = CARPETA / "esquema.json"
    esquema.write_text(json.dumps(ESQUEMA), "utf-8")
    subprocess.run([os.environ["CODEX"], "exec", "-m", "gpt-6.1-terra", "-c", "model_reasoning_effort=xhigh", "-s", "read-only", "--skip-git-repo-check", "-C", str(CARPETA),
                    "--output-schema", str(esquema), "-o", str(salida), "-"], input=orden.encode("utf-8"), capture_output=True, check=True)
    textos_ = json.loads(salida.read_text("utf-8"))["textos"]
    salida.unlink()
    return [(x["n"], x["texto"].replace("\u2019", "'").replace("\u2026", "...")) for x in textos_]


def guardar(codigo, d):
    (CARPETA / f"{codigo}.json").write_text(json.dumps({t: d.get(t, "") for t in textos()}, ensure_ascii=False, indent=1) + "\n", "utf-8")


def revisar(codigo):
    claves, d = list(textos().items()), cargar(codigo)
    nombre = IDIOMAS[codigo][3]
    orden = (CARPETA / "revision.md").read_text("utf-8").replace("{IDIOMA}", nombre) + "\n" + "\n".join(
        f"{i} [{que}; máximo {cabe} letras{'; ' + NOTAS[t] if t in NOTAS else ''}]\n  es: «{t}»\n  {codigo}: «{d[t]}»" for i, (t, (que, cabe)) in enumerate(claves))
    for n, texto in terra(orden, CARPETA / f"{codigo}.salida.json"):
        t = claves[n][0]
        if texto != d[t]:
            mal = [m for m in problemas(codigo, {**d, t: texto}) if m[0] == t]
            print(f"{codigo} {'NO VALE ' + mal[0][1] if mal else ''}\n   - {d[t]}\n   + {texto}", flush=True)
            d[t] = d[t] if mal else texto
    guardar(codigo, d)


def pedir(codigo):
    claves, d = list(textos().items()), {}
    base, nombre = IDIOMAS[codigo][2], IDIOMAS[codigo][3]
    ficha = lambda i: f"{i} [{claves[i][1][0]}; máximo {claves[i][1][1]} letras{'; ' + NOTAS[claves[i][0]] if claves[i][0] in NOTAS else ''}]: «{claves[i][0]}»"
    cabeza = (CARPETA / "encargo.md").read_text("utf-8").replace("{IDIOMA}", nombre)
    if base != codigo:
        cabeza += f"\nEl juego no existe en {nombre}: el resto de la campaña saldrá en inglés. Los ejemplos van en inglés; tú traduce al {nombre} y deja los nombres propios reconocibles.\n"
    cabeza += "\n# Frases oficiales del juego, para los nombres y las voces\n" + paralelos(codigo)
    pendientes, notas = range(len(claves)), ""
    for vuelta in range(4):
        orden = cabeza + "\n\n# Textos que hay que traducir\n" + "\n".join(map(ficha, pendientes)) + notas
        for n, texto in terra(orden, CARPETA / f"{codigo}.salida.json"):
            if n in pendientes:
                d[claves[n][0]] = texto
        mal = dict(problemas(codigo, d))
        guardar(codigo, d)
        print(codigo, "vuelta", vuelta + 1, "-", len(mal), "por arreglar", flush=True)
        if not mal:
            return
        pendientes = [i for i, (t, _) in enumerate(claves) if t in mal]
        notas = "\n\n# Corrige\nEstos ya los tradujiste, pero no valen. Rehazlos:\n" + "\n".join(f"{i}: «{d.get(claves[i][0], '')}»: {mal[claves[i][0]]}" for i in pendientes)


if __name__ == "__main__":
    if sys.argv[1:2] in (["pedir"], ["revisar"]):
        for c in sys.argv[2:]:
            {"pedir": pedir, "revisar": revisar}[sys.argv[1]](c)
    else:
        for c in sys.argv[1:] or IDIOMAS:
            m = problemas(c, cargar(c)) if c != "es" else []
            print(c, "bien" if not m else m)
