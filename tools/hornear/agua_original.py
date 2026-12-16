"""1.4.1: máscara de agua a partir de la geometría de agua ORIGINAL (rejilla_w.npy de compilar.py), no del color.

Uso: python3 tools/hornear/agua_original.py <rejilla_w.npy> assets/mapas/<id> [--escala 4]
Mismo formato que agua_mascara.py: R = agua, G = agua difuminada (espuma de la orilla)."""
import json, sys
import numpy as np
from PIL import Image, ImageFilter

def main():
    w = np.load(sys.argv[1]); carpeta = sys.argv[2].rstrip("/")
    esc = int(sys.argv[sys.argv.index("--escala") + 1]) if "--escala" in sys.argv else 4
    d = json.load(open(carpeta + "/mapa.json"))
    W, H = int(d["ancho"]), int(d["alto"]); tw, th = (W + esc - 1) // esc, (H + esc - 1) // esc
    if not (w > 0).any():
        print(carpeta, "sin agua original"); return
    m = Image.fromarray((w > 0).astype(np.uint8) * 255, "L").resize((tw, th), Image.BILINEAR)
    m = m.filter(ImageFilter.GaussianBlur(0.8))
    orilla = m.filter(ImageFilter.GaussianBlur(max(2.0, 28.0 / esc)))
    out = np.zeros((th, tw, 3), np.uint8); out[..., 0] = np.asarray(m); out[..., 1] = np.asarray(orilla)
    Image.fromarray(out, "RGB").save(carpeta + "/agua.png", optimize=False)
    print(carpeta, "agua.png", (tw, th), "agua %.2f %%" % (100.0 * (out[..., 0] > 127).mean()))

if __name__ == "__main__":
    main()
