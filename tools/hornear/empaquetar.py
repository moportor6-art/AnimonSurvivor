# 1.1.5: empaqueta la salida de zona.py (suelo.jpg, colision.png, mapa.json) como mapa del juego: teselas suelo_X_Y.jpg, mini.jpg y mapa.json.
# uso: empaquetar.py <salida_zona> <destino_assets_mapas/idmapa>
import json, os, shutil, sys
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
S, D = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/'
os.makedirs(D, exist_ok=True)
mj = json.load(open(S + 'mapa.json'))
if os.path.exists(D + 'mapa.json'):   # 1.4: al re-hornear un mapa se conserva su punto de inicio
    mj['inicio'] = json.load(open(D + 'mapa.json')).get('inicio', mj.get('inicio'))
im = Image.open(S + 'suelo.jpg').convert('RGB'); T = 2048; tes = []
for y in range(0, im.height, T):
    for x in range(0, im.width, T):
        n = 'suelo_%d_%d.jpg' % (x // T, y // T); im.crop((x, y, min(im.width, x + T), min(im.height, y + T))).save(D + n, quality=88); tes.append([n, x, y])
m = im.copy(); m.thumbnail((512, 512)); m.save(D + 'mini.jpg', quality=85)
shutil.copy(S + 'colision.png', D + 'colision.png')
mj['teselas'] = tes; json.dump(mj, open(D + 'mapa.json', 'w')); print(D, im.size, len(tes))
