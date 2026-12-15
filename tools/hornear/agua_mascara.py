"""0.18.2: máscara de agua de una zona horneada en 3D (para el shader de suelo, scripts/world/suelo.gd).

Uso: python3 tools/hornear/agua_mascara.py assets/mapas/ruta1 [--escala 4]

Lee las teselas s3d_*.jpg, marca como agua los píxeles azules, quita las franjas finas (la línea azul de los
puentes) y guarda agua.png a 1/escala del mapa: R = agua, G = agua difuminada (para la espuma de la orilla).
También imprime la mediana de la hierba (verde) para ajustar "verde" en data/mapas.json.
"""
import json, sys
import numpy as np
from PIL import Image, ImageFilter

def main():
    carpeta = sys.argv[1].rstrip("/")
    esc = int(sys.argv[sys.argv.index("--escala") + 1]) if "--escala" in sys.argv else 4
    d = json.load(open(carpeta + "/mapa.json"))
    W, H = int(d["ancho"]), int(d["alto"])
    w, h = (W + esc - 1) // esc, (H + esc - 1) // esc
    lienzo = Image.new("RGB", (w, h))
    verdes = []
    for t, x, y in d["vista3d"]["teselas"]:
        im = Image.open(carpeta + "/" + t).convert("RGB")
        a = np.asarray(im).reshape(-1, 3)[::97].astype(int)
        verdes.append(a[(a[:, 1] > a[:, 0] + 15) & (a[:, 1] > a[:, 2] + 15)])
        lienzo.paste(im.resize((max(1, im.width // esc), max(1, im.height // esc)), Image.BILINEAR), (int(x) // esc, int(y) // esc))
    a = np.asarray(lienzo).astype(float) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # agua horneada: azul saturado (barandillas y metal gris azulado no; el blanco del borde tampoco)
    agua = (b > 0.66) & (b - r > 0.3) & (b > g + 0.08)
    m = Image.fromarray(agua.astype(np.uint8) * 255, "L")
    k = max(3, (12 // esc) | 1)  # apertura: quita franjas de menos de ~12 px del mapa
    m = m.filter(ImageFilter.MinFilter(k)).filter(ImageFilter.MaxFilter(k))
    # sin manchas sueltas (charcos de color de algún prop): solo zonas de agua grandes
    from scipy import ndimage
    et, n = ndimage.label(np.asarray(m) > 127)
    if n:
        areas = ndimage.sum(np.ones_like(et), et, range(1, n + 1))
        grandes = np.isin(et, 1 + np.nonzero(areas >= 6000 / (esc * esc))[0])
        m = Image.fromarray(grandes.astype(np.uint8) * 255, "L")
    m = m.filter(ImageFilter.GaussianBlur(0.8))
    orilla = m.filter(ImageFilter.GaussianBlur(max(2.0, 28.0 / esc)))
    out = np.zeros((h, w, 3), np.uint8)
    out[..., 0] = np.asarray(m)
    out[..., 1] = np.asarray(orilla)
    Image.fromarray(out, "RGB").save(carpeta + "/agua.png", optimize=False)
    v = np.concatenate(verdes) if verdes else np.zeros((1, 3))
    print(carpeta, "agua.png", (w, h), "píxeles de agua %.1f %%" % (100.0 * (out[..., 0] > 127).mean()),
          "mediana hierba", np.median(v, 0).astype(int).tolist())

if __name__ == "__main__":
    main()
