"""0.18.2: mapa de oclusión de una zona en vista 3D, para que lo que está delante (acantilados, mesetas) tape a Trey.

Uso: python3 tools/hornear/oclusion.py assets/mapas/ruta1

En la vista oblicua cada punto del suelo (x, z) se dibuja en y' = z − altura·cizalla·ppu, y lo que está más al sur
se pinta encima. Para cada píxel de pantalla (x, y') guarda la z del suelo que se ve ahí (el más al sur que lo cubre).
Si esa z queda por delante de los pies de Trey, algo lo tapa (scripts/world/vista3d.gd). Sale oclusion.png con la
misma rejilla que alturas.png: z / alto en 16 bits (R alto, G bajo).
"""
import json, sys
import numpy as np
from PIL import Image

def main():
    carpeta = sys.argv[1].rstrip("/")
    d = json.load(open(carpeta + "/mapa.json"))
    V = d["vista3d"]
    W, H = float(d["ancho"]), float(d["alto"])
    alt = np.asarray(Image.open(carpeta + "/" + V["alturas"]).convert("L")).astype(np.float64) / 255.0
    h = V["h_min"] + alt * (V["h_max"] - V["h_min"])
    corte, pend = float(V.get("corte", 1000.0)), float(V.get("pendiente", 1.0))
    h = np.where(h < corte, h, corte + (h - corte) * pend)
    rh, rw = h.shape
    cel = H / rh                      # px del mapa por fila
    desp = float(V["cizalla"]) * float(d["ppu"]) / cel   # filas que sube cada unidad de altura
    zf = np.arange(rh, dtype=np.float64)[:, None] + 0.5
    yp = zf - h * desp                 # fila de pantalla donde cae cada punto del suelo
    O = np.tile(zf, (1, rw))           # por defecto, lo que hay en llano
    for x in range(rw):
        col = yp[:, x]
        # de norte a sur: lo de más al sur pinta encima; cada tramo cubre de su fila anterior a la suya
        for z in range(rh):
            a = col[z - 1] if z > 0 else col[z]
            b = col[z]
            lo, hi = int(np.floor(min(a, b))), int(np.ceil(max(a, b)))
            lo, hi = max(lo, 0), min(hi, rh - 1)
            if hi >= lo:
                O[lo:hi + 1, x] = z + 0.5
    v = np.clip(O * cel / H, 0.0, 1.0) * 65535.0
    out = np.zeros((rh, rw, 3), np.uint8)
    out[..., 0] = (v // 256).astype(np.uint8)
    out[..., 1] = (v % 256).astype(np.uint8)
    Image.fromarray(out, "RGB").save(carpeta + "/oclusion.png")
    print(carpeta, "oclusion.png", (rw, rh))

if __name__ == "__main__":
    main()
