"""0.18.2: rellena con hierba las partes transitables de una zona que el horneado dejó en blanco o en negro
(fuera de la malla original, p. ej. los bordes izquierdo y superior de la Zona 18).

Uso: python3 tools/hornear/rellenar.py assets/mapas/ruta18

Toma un parche de hierba del propio mapa (el cuadrado más verde y uniforme), lo repite y lo funde con un borde
suave en las teselas 3D (s3d_*) y 2D (suelo_*). Solo cambia zonas grandes de blanco o negro puro.
"""
import json, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

def parche(imgs, lado=256):
    mejor, pm = -1e9, None
    for im in imgs:
        a = np.asarray(im).astype(float)
        for y in range(0, a.shape[0] - lado, lado // 2):
            for x in range(0, a.shape[1] - lado, lado // 2):
                b = a[y:y + lado, x:x + lado]
                verde = (b[..., 1] - np.maximum(b[..., 0], b[..., 2])).mean()
                p = verde - b.std() * 0.5
                if p > mejor:
                    mejor, pm = p, b
    # bordes que casan al repetir: mezcla con la copia espejada
    return ((pm + pm[::-1, ::-1]) / 2).astype(np.uint8) if pm is not None else None

def rellenar(ruta, p):
    im = Image.open(ruta).convert("RGB")
    a = np.asarray(im).astype(float)
    vacio = (a.min(-1) > 248) | (a.max(-1) < 8)
    et, n = ndimage.label(vacio)
    if n == 0:
        return 0
    areas = ndimage.sum(np.ones_like(et), et, range(1, n + 1))
    m = np.isin(et, 1 + np.nonzero(areas >= max(200, a.shape[0] * a.shape[1] // 2000))[0])
    if not m.any():
        return 0
    h, w = m.shape
    rep = np.tile(p, (h // p.shape[0] + 1, w // p.shape[1] + 1, 1))[:h, :w].astype(float)
    k = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4))).astype(float)[..., None] / 255.0
    out = a * (1 - k) + rep * k
    Image.fromarray(out.astype(np.uint8)).save(ruta, quality=92)
    return int(m.sum())

def main():
    carpeta = sys.argv[1].rstrip("/")
    d = json.load(open(carpeta + "/mapa.json"))
    teselas = [t[0] for t in d["teselas"]] + [t[0] for t in d.get("vista3d", {}).get("teselas", [])]
    p = parche([Image.open(carpeta + "/" + t).convert("RGB") for t in teselas[:4]])
    total = 0
    for t in teselas:
        total += rellenar(carpeta + "/" + t, p)
    # minimapa: mismo arreglo con un parche a su escala
    mini = Image.open(carpeta + "/mini.jpg").convert("RGB")
    total += rellenar(carpeta + "/mini.jpg", parche([mini], 32))
    print(carpeta, "píxeles rellenados", total)

if __name__ == "__main__":
    main()
