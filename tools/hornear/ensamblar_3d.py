# 1.1.4: ensambla la vista 3D de un mapa horneado: teselas s3d_*.jpg (la imagen oblicua sobre el suelo 2D), alturas.png y el bloque vista3d.
# uso: ensamblar_3d.py <carpeta_mapa> <z3d.png> <suelo_2d.jpg> <rejilla_h.npy>   (luego: oclusion.py <carpeta_mapa>)
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage
Image.MAX_IMAGE_PIXELS = None
D, Z3, S2, RH = sys.argv[1].rstrip('/') + '/', sys.argv[2], sys.argv[3], sys.argv[4]
mj = json.load(open(D + 'mapa.json'))
im = Image.open(Z3).convert('RGBA')
base = Image.open(S2).convert('RGBA'); assert base.size == im.size, (base.size, im.size)
base.alpha_composite(im); full = base.convert('RGB')
T = 2048; tes = []
for y in range(0, full.height, T):
    for x in range(0, full.width, T):
        n = 's3d_%d_%d.jpg' % (x // T, y // T); full.crop((x, y, min(full.width, x + T), min(full.height, y + T))).save(D + n, quality=88); tes.append([n, x, y])
h = np.load(RH); hay = h > -1e8
hmin = float(h[hay].min()); hmax = float(min(h[hay].max(), 60))
hh = ndimage.gaussian_filter(np.where(hay, np.clip(h, hmin, hmax), hmin), 1.0)
Image.fromarray(((hh - hmin) / (hmax - hmin) * 255).round().astype(np.uint8)).save(D + 'alturas.png')
mj['vista3d'] = {"teselas": tes, "alturas": "alturas.png", "h_min": round(hmin, 3), "h_max": round(hmax, 3), "cizalla": 0.7, "corte": 10.0, "pendiente": 0.3}
json.dump(mj, open(D + 'mapa.json', 'w'))
print(D, hmin, hmax, h.shape, len(tes))
