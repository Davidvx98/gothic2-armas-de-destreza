"""python -X utf8 mide.py: enseña terra.json y comprueba que cabe en pantalla."""
import json
from pathlib import Path
j = json.loads((Path(__file__).parent / "terra.json").read_text("utf-8"))
mal = []
def tope(t, n, que):
    if len(t) > n: mal.append(f"{que}: {len(t)} > {n}")
    return f"{len(t):3} {t}"
print(tope(j["titulo"], 34, "titulo")); [print(tope(x, 45, "ficha")) for x in j["ficha"]]
for i, p in enumerate(j["paginas"], 1):
    tope(" ".join(p), 405, f"pagina {i}"); print(f"--- {i} ({sum(map(len, p))})", *p, sep="\n  ")
print("DIARIO", tope(j["diario"], 300, "diario"))
for k in ("lares_quien", "lares_pistas", "cassia", "jesper", "ramirez"):
    c = j[k]; print("==", k, "|", tope(c["opcion"], 50, k))
    for f in c["frases"]: print("  ", f["quien"][:2], tope(f["texto"], 110, k))
    print("   DIARIO", tope(c["diario"], 200, k))
print(len(j["historia"].split()), "palabras\n" + j["historia"])
json.dumps(j, ensure_ascii=False).encode("cp1252")
assert len(j["paginas"]) == 10 and not mal, mal
