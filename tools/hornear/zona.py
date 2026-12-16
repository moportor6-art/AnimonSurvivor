# Crea un mapa jugable: imagen horneada de la zona + rejilla de colisiones (transitable / bloqueado)
import json, sys, os, numpy as np, subprocess
from PIL import Image, ImageDraw
from scipy import ndimage
D, ID = os.path.abspath(sys.argv[1]), sys.argv[2]; x0, z0, x1, z1 = [float(v) for v in sys.argv[3:7]]; PPU = float(sys.argv[7]); OUT = sys.argv[8]
CEL = 0.5
G = "/home/claude/godot/Godot_v4.3-stable_linux.x86_64"
# 1) rejilla de alturas de la zona
subprocess.run(["python3", "/home/claude/bake/compilar.py", D, str(x0), str(z0), str(x1), str(z1), str(CEL)], check=True, capture_output=True)
h = np.load(D + "/rejilla_h.npy"); w = np.load(D + "/rejilla_w.npy")
H, W = h.shape
hay = h > -1e8
nivel = float(np.median(h[hay & (w == 0)]))
tol = float(sys.argv[9]) if len(sys.argv) > 9 else 99.0
camin = hay & (w == 0) & (np.abs(h - nivel) <= tol)
# pendientes fuertes (bordes de acantilado)
gy, gx = np.gradient(np.where(hay, h, nivel - 50))
camin &= ~ndimage.binary_dilation(np.hypot(gx, gy) >= float(os.environ.get("PEND", "1.6")), iterations=1)
# colliders sólidos: sus paredes (triángulos verticales) se dibujan en planta como líneas; los huecos pequeños
# que encierran (troncos, rocas, columnas) se rellenan; los recintos grandes (plazas, fortalezas) quedan libres
ct = np.load(D + "/col_tris.npy")
pared = np.zeros((H, W), bool)
if len(ct):
    a3 = ct[:, 0:3]; b3 = ct[:, 3:6]; c3 = ct[:, 6:9]
    nrm = np.cross(b3 - a3, c3 - a3); nrm /= (np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9)
    ymin = np.minimum(np.minimum(a3[:, 1], b3[:, 1]), c3[:, 1]); ymax = np.maximum(np.maximum(a3[:, 1], b3[:, 1]), c3[:, 1])
    v = ct[(np.abs(nrm[:, 1]) < 0.6) & (ymax - ymin > 0.3) & (ymax > nivel + float(os.environ.get("ALTO_MIN", "-1e9")))]   # 1.1.3: ALTO_MIN ignora muros bajo el suelo (cuencas, cimientos)
    img = Image.new("L", (W, H), 0); dr = ImageDraw.Draw(img)
    for t in v:
        pts = [((t[0] - x0) / CEL, (t[2] - z0) / CEL), ((t[3] - x0) / CEL, (t[5] - z0) / CEL), ((t[6] - x0) / CEL, (t[8] - z0) / CEL)]
        dr.line(pts + [pts[0]], fill=255, width=2)
    pared = np.asarray(img) > 0
    lleno = ndimage.binary_fill_holes(pared)
    huecos, nh = ndimage.label(lleno & ~pared)
    if nh:
        tams = ndimage.sum(np.ones_like(huecos), huecos, range(1, nh + 1))
        chicos = np.isin(huecos, [i + 1 for i, t in enumerate(tams) if t * CEL * CEL < float(os.environ.get("HUECO", "80"))])
        pared |= chicos
camin &= ~pared
camin = ndimage.binary_opening(camin, iterations=1)
# componente conexa mayor
lab, n = ndimage.label(camin)
if n > 0:
    if os.environ.get("PUNTO"):
        px, pz = [float(v) for v in os.environ["PUNTO"].split(",")]
        i, j = int((px - x0) / CEL), int((pz - z0) / CEL)
        sub = lab[max(0, j - 20):j + 20, max(0, i - 20):i + 20]
        vals = sub[sub > 0]
        elegido = int(np.bincount(vals).argmax()) if len(vals) else 1
        camin = lab == elegido
    else:
        tam = ndimage.sum(camin, lab, range(1, n + 1))
        camin = lab == (int(np.argmax(tam)) + 1)
print(ID, "nivel", round(nivel, 2), "transitable %", round(camin.mean() * 100, 1))
if not os.environ.get("RECORTADO"):
    yy, xx = np.nonzero(camin); m_ = 10.0
    nx0, nx1 = x0 + xx.min() * CEL - m_, x0 + (xx.max() + 1) * CEL + m_
    nz0, nz1 = z0 + yy.min() * CEL - m_, z0 + (yy.max() + 1) * CEL + m_
    env = dict(os.environ, RECORTADO="1")
    if not os.environ.get("PUNTO"):
        cy_, cx_ = ndimage.center_of_mass(camin)
        ys_, xs_ = np.nonzero(camin); k_ = int(np.argmin((ys_ - cy_) ** 2 + (xs_ - cx_) ** 2))   # 1.4: la celda transitable más cercana al centro (el centro puede caer en un hueco)
        env["PUNTO"] = "%f,%f" % (x0 + xs_[k_] * CEL, z0 + ys_[k_] * CEL)
    subprocess.run(["python3", sys.argv[0], sys.argv[1], ID, str(nx0), str(nz0), str(nx1), str(nz1)] + sys.argv[7:], check=True, env=env)
    sys.exit(0)
import os
os.makedirs(OUT, exist_ok=True)
Image.fromarray((camin * 255).astype(np.uint8)).save(OUT + "/colision.png")
# 2) imagen horneada
subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1280x1024x24", G, "--path", "/home/claude/bake/proj", "--rendering-driver", "opengl3", "-s", "hornear.gd", "--",
  "--gltf", D + "/mapa_i.gltf", "--mats", D, "--out", "/tmp/zona.png", "--x0", str(x0), "--z0", str(z0), "--x1", str(x1), "--z1", str(z1), "--ppu", str(PPU), "--tile", "1000"], check=True, capture_output=True)
im = Image.open("/tmp/zona.png").convert("RGB")
im.save(OUT + "/suelo.jpg", quality=90)
# vista previa con colisiones
pv = im.copy().resize((im.width // 4, im.height // 4))
m = Image.fromarray(((~camin) * 120).astype(np.uint8)).resize(pv.size)
roj = Image.new("RGB", pv.size, (255, 0, 0)); pv.paste(roj, (0, 0), m)
pv.save(OUT + "/previa.png")
# centro transitable más cercano al centro de la zona
yy, xx = np.nonzero(camin); cy, cx = H / 2, W / 2; k = np.argmin((yy - cy) ** 2 + (xx - cx) ** 2)
json.dump({"id": ID, "x0": x0, "z0": z0, "x1": x1, "z1": z1, "ppu": PPU, "cel": CEL, "nivel": nivel,
           "inicio": [float(xx[k]) * CEL * PPU, float(yy[k]) * CEL * PPU], "ancho": im.width, "alto": im.height}, open(OUT + "/mapa.json", "w"))
