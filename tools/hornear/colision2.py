# 0.14.1: rehace la rejilla de colisiones de una zona ya horneada SIN el corte por "nivel":
# transitable = suelo seco (no agua) cuyo paso entre celdas vecinas no supere PASO de altura (rampas, escaleras,
# puentes y plazas elevadas sí; acantilados no) + paredes de colliders; conexo a pie desde el inicio.
import json, sys, os, numpy as np, subprocess
from collections import deque
from PIL import Image, ImageDraw
from scipy import ndimage
D, ID, DST = sys.argv[1], sys.argv[2], sys.argv[3]
PASO = float(os.environ.get("PASO", "0.55")); HUECO = float(os.environ.get("HUECO", "80"))
mj = json.load(open(DST + "/mapa.json")) if os.path.exists(DST + "/mapa.json") else json.load(open("/home/claude/bake/out/%s/mapa.json" % ID))
x0, z0, x1, z1, CEL = mj["x0"], mj["z0"], mj["x1"], mj["z1"], mj["cel"]
ini_mundo = (x0 + mj["inicio"][0] / mj["ppu"], z0 + mj["inicio"][1] / mj["ppu"])
if os.environ.get("BOUNDS"):
    x0, z0, x1, z1 = [float(v) for v in os.environ["BOUNDS"].split(",")]
subprocess.run(["python3", "/home/claude/bake/compilar.py", D, str(x0), str(z0), str(x1), str(z1), str(CEL)], check=True, capture_output=True)
h = np.load(D + "/rejilla_h.npy"); w = np.load(D + "/rejilla_w.npy"); H, W = h.shape
seco = (h > -1e8) & (w == 0)
hmax = ndimage.maximum_filter(np.where(h > -1e8, h, -1e9), size=5); hmin = ndimage.minimum_filter(np.where(h > -1e8, h, 1e9), size=5)
ct = np.load(D + "/col_tris.npy"); pared = np.zeros((H, W), bool)
if len(ct):
    a3 = ct[:, 0:3]; b3 = ct[:, 3:6]; c3 = ct[:, 6:9]
    nrm = np.cross(b3 - a3, c3 - a3); nrm /= (np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9)
    ymin = np.minimum(np.minimum(a3[:, 1], b3[:, 1]), c3[:, 1]); ymax = np.maximum(np.maximum(a3[:, 1], b3[:, 1]), c3[:, 1])
    v = ct[(np.abs(nrm[:, 1]) < 0.6) & (ymax - ymin > 0.3)]
    img = Image.new("L", (W, H), 0); dr = ImageDraw.Draw(img)
    for t in v:
        # una pared solo bloquea si sobresale por encima del suelo que la rodea (no los costados de puentes/plataformas)
        cx = int(((t[0] + t[3] + t[6]) / 3 - x0) / CEL); cz = int(((t[2] + t[5] + t[8]) / 3 - z0) / CEL)
        if 0 <= cx < W and 0 <= cz < H and h[cz, cx] > -1e8:
            if max(t[1], t[4], t[7]) < h[cz, cx] + 0.35:
                continue
            # muro invisible: ningún objeto visible cerca se eleva sobre la base del collider
            if hmax[cz, cx] < max(min(t[1], t[4], t[7]), hmin[cz, cx]) + 0.35:
                continue
        pts = [((t[0] - x0) / CEL, (t[2] - z0) / CEL), ((t[3] - x0) / CEL, (t[5] - z0) / CEL), ((t[6] - x0) / CEL, (t[8] - z0) / CEL)]
        dr.line(pts + [pts[0]], fill=255, width=2)
    pared = np.asarray(img) > 0
    lleno = ndimage.binary_fill_holes(pared); huecos, nh = ndimage.label(lleno & ~pared)
    if nh:
        tams = ndimage.sum(np.ones_like(huecos), huecos, range(1, nh + 1))
        pared |= np.isin(huecos, [i + 1 for i, t in enumerate(tams) if t * CEL * CEL < HUECO])
# pared sobre suelo visible y continuo (sin escalón a ambos lados) = muro invisible → se libera
hp = np.where(h > -1e8, h, -1e9)
def cont(a, b): return np.abs(hp - a) <= PASO
hl = np.roll(hp, 1, 1); hr = np.roll(hp, -1, 1); hu = np.roll(hp, 1, 0); hd = np.roll(hp, -1, 0)
libre = seco & ((cont(hl, 0) & cont(hr, 0)) | (cont(hu, 0) & cont(hd, 0)))
pared &= ~libre
cand = seco & ~pared
cand = ndimage.binary_opening(cand, iterations=1)
# BFS a pie con límite de escalón
ix, iz = int((ini_mundo[0] - x0) / CEL), int((ini_mundo[1] - z0) / CEL)
if not cand[iz, ix]:
    yy, xx = np.nonzero(cand); k = np.argmin((yy - iz) ** 2 + (xx - ix) ** 2); iz, ix = yy[k], xx[k]
ok = np.zeros((H, W), bool); ok[iz, ix] = True; q = deque([(iz, ix)])
while q:
    y, x = q.popleft(); hy = h[y, x]
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ny, nx = y + dy, x + dx
        if 0 <= ny < H and 0 <= nx < W and not ok[ny, nx] and cand[ny, nx] and abs(h[ny, nx] - hy) <= PASO:
            ok[ny, nx] = True; q.append((ny, nx))
yy_, xx_ = np.nonzero(ok)
print(ID, "transitable %.1f%%" % (ok.mean() * 100), "forma", ok.shape, "bbox mundo", x0 + xx_.min() * CEL, z0 + yy_.min() * CEL, x0 + (xx_.max() + 1) * CEL, z0 + (yy_.max() + 1) * CEL)
if os.environ.get("BOUNDS"):
    np.save("/tmp/ok_%s.npy" % ID, ok); sys.exit(0)
Image.fromarray((ok * 255).astype(np.uint8)).save("/tmp/col2_%s.png" % ID)
mini = Image.open(DST + "/mini.jpg").convert("RGB"); m = Image.fromarray(((~ok) * 110).astype(np.uint8)).resize(mini.size, Image.NEAREST)
o = mini.copy(); o.paste(Image.new("RGB", mini.size, (255, 0, 0)), (0, 0), m); o.resize((mini.width * 2, mini.height * 2)).save("/tmp/col2v_%s.png" % ID)
