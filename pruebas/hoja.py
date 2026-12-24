"""python hoja.py <salida.png> <fotos...>: junta fotos en una lamina de dos columnas."""
import sys
from PIL import Image
im = [Image.open(f).convert("RGB") for f in sys.argv[2:]]
w, h = 660, int(660 * im[0].size[1] / im[0].size[0])
o = Image.new("RGB", (2 * w, h * ((len(im) + 1) // 2)))
for k, x in enumerate(im): o.paste(x.resize((w, h)), ((k % 2) * w, k // 2 * h))
o.save(sys.argv[1])
