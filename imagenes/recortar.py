"""python recortar.py: de cada AD_*.png (fondo magenta) saca recortadas/AD_*.png (RGBA) y junta todas en lamina.png."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = Path(__file__).parent
# Tramo del largo (0 = punta, 1 = pomo) donde se mide el eje. Las curvas se miden en el mango y las dobles en el asta.
TRAMO = {"AD_KRIS": None, "AD_DRAGON": (.82, .90), "AD_SAQUEADORA": (.81, .91), "AD_SOL": (.84, .93), "AD_LUNA": (.84, .93),
         "AD_CUERVO": (.82, .92), "AD_FILO": (.77, .90), "AD_TORBELLINO": (.38, .62), "AD_MENGUANTE": (.36, .64)}


def magenta(rgb):
    return np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]


def quitar_fondo(im):
    rgb = np.asarray(im.convert("RGB"), float)
    borde = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    fondo = np.median(borde, 0)
    m = magenta(rgb) / magenta(fondo)
    assert (magenta(borde) / magenta(fondo) > .8).all(), "el arma toca el borde de la imagen"
    # Solo es transparente lo que esta a 4 px del fondo: el cuero rojo del interior no.
    cerca = np.asarray(Image.fromarray((m > .3).astype("uint8") * 255).filter(ImageFilter.MaxFilter(9))) > 0
    alfa = np.where(cerca, np.clip(1 - (m - .04) / .88, 0, 1), 1)
    alfa[alfa < .2] = 0
    a = np.maximum(alfa, .2)[..., None]
    limpio = np.clip((rgb - (1 - a) * fondo) / a, 0, 255)
    # Reflejo rosa del fondo, en toda el arma: bajar R y B hasta el verde (ninguna lleva morado; el rojo carmesi queda rojo oscuro).
    limpio = limpio - np.clip(magenta(limpio), 0, None)[..., None] * [1, 0, 1]
    return Image.fromarray(np.dstack([limpio, alfa * 255]).round().astype("uint8"), "RGBA")


def recorte(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 * (v > 20)).getbbox())


def angulo(im, tramo):
    if not tramo:
        return 0.0
    a = np.asarray(im.getchannel("A")) > 128
    xs = np.arange(int(a.shape[1] * tramo[0]), int(a.shape[1] * tramo[1]))
    filas = np.arange(a.shape[0])
    centro = [np.median(filas[a[:, x]]) for x in xs]
    return float(np.degrees(np.arctan(np.polyfit(xs, centro, 1)[0])))


def main():
    (AQUI / "recortadas").mkdir(exist_ok=True)
    hechas = []
    for linea in (AQUI / "armas.txt").read_text(encoding="utf-8").splitlines():
        f = AQUI / linea.split(" |")[0]
        if not f.exists():
            print("FALTA", f.name)
            continue
        im = recorte(quitar_fondo(Image.open(f)))
        g = angulo(im, TRAMO.get(f.stem, (.05, .65)))
        if abs(g) > .15:
            im = recorte(im.rotate(g, Image.BICUBIC, expand=True))
        im.save(AQUI / "recortadas" / f.name)
        p = np.asarray(im, float)
        rosa = int(((magenta(p) > 60) & (p[..., 3] > 30)).sum())
        print(f"{f.name:20} {im.width}x{im.height}  giro {g:+.2f}  pixeles rosas {rosa}")
        hechas.append((f.stem, im))

    ancho, alto = 1000, 330
    lam = Image.new("RGB", (ancho * 2, alto * ((len(hechas) + 1) // 2)), (46, 46, 46))
    d, letra = ImageDraw.Draw(lam), ImageFont.load_default(18)
    for i, (nombre, im) in enumerate(hechas):
        x, y = i % 2 * ancho, i // 2 * alto
        e = min((ancho - 50) / im.width, (alto - 50) / im.height)
        im = im.resize((round(im.width * e), round(im.height * e)), Image.LANCZOS)
        lam.paste(im, (x + (ancho - im.width) // 2, y + 35 + (alto - 45 - im.height) // 2), im)
        d.text((x + 12, y + 8), nombre, (230, 230, 230), letra)
    lam.save(AQUI / "lamina.png")


if __name__ == "__main__":
    main()
