# Exporta un mapa original de LumenTale (prefab de Addressables) a glTF con transformaciones de mundo,
# terrenos horneados (heightmap + splat original) y datos de colisión 2D (vista cenital: x = X, y = -Z).
# uso: exportar_mapa.py "<ruta prefab>" <salida_dir>
import UnityPy, sys, os, json, math, struct, time
import numpy as np
from PIL import Image
sys.path.insert(0, '/home/claude/bake')
from explore import entries, keys, m, ids, AA
from UnityPy.helpers.MeshHelper import MeshHandler

P, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT + "/tex", exist_ok=True)
def info(path):
    for e in entries:
        if keys[e[5]] == path:
            return ids[e[0]], [AA + "StandaloneWindows64/" + ids[entries[x][0]].split('\\')[-1] for x in m.get(e[2], [])]
guid, bs = info(P)
t0 = time.time()
env = UnityPy.load(*bs)
print("cargado", len(bs), round(time.time() - t0))

# ---------------------------------------------------------------- matrices
def trs(t):
    p = t.m_LocalPosition; q = t.m_LocalRotation; s = t.m_LocalScale
    x, y, z, w = q.x, q.y, q.z, q.w
    R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                  [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                  [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    M = np.eye(4); M[:3, :3] = R @ np.diag([s.x, s.y, s.z]); M[:3, 3] = [p.x, p.y, p.z]
    return M

def comp(g, tn):
    for c in g.m_Component:
        if c.component.type.name == tn:
            return c.component.read()
    return None

SKIP_MAT = ("GodRays", "FakePointLight", "FakeSpotLight", "BillboardGrass", "Fire", "Particle", "Smoke", "Lit")
TEXPROP = ["_MainTex", "_BaseMap", "_Texture2D", "_Tex_A", "_Terrain", "_FoliageTex", "_TextureSample", "_Tex_B"]
texcache = {}
matinfo = {}
def exportar_tex(t, key):
    if key not in texcache:
        fn = "tex/%d.png" % len(texcache)
        try:
            im = t.image.convert("RGBA")
            if max(im.size) > 1024:
                im.thumbnail((1024, 1024))
            im.save(OUT + "/" + fn)
            texcache[key] = fn
        except Exception:
            texcache[key] = None
    return texcache[key]

## Todas las propiedades del material (para reconstruir sus shaders originales al hornear)
def info_mat(mat):
    if mat.m_Name in matinfo:
        return
    sp = mat.m_SavedProperties
    tx = {}; esc = {}
    for k, v in sp.m_TexEnvs:
        if v.m_Texture.path_id:
            try:
                t = v.m_Texture.read()
                f = exportar_tex(t, (v.m_Texture.file_id, v.m_Texture.path_id, t.m_Name))
                if f:
                    tx[k] = f; esc[k] = [v.m_Scale.x, v.m_Scale.y, v.m_Offset.x, v.m_Offset.y]
            except Exception:
                pass
    try:
        sh = mat.m_Shader.read().m_ParsedForm.m_Name
    except Exception:
        sh = ""
    matinfo[mat.m_Name] = {"shader": sh, "tex": tx, "esc": esc,
        "colores": {k: [x if math.isfinite(x) else 0.0 for x in (v.r, v.g, v.b, v.a)] for k, v in sp.m_Colors},
        "floats": {k: (v if math.isfinite(v) else 0.0) for k, v in sp.m_Floats}}

def tex_de(mat):
    tenv = dict((k, v) for k, v in mat.m_SavedProperties.m_TexEnvs)
    for k in TEXPROP:
        v = tenv.get(k)
        if v and v.m_Texture.path_id:
            try:
                t = v.m_Texture.read()
            except Exception:
                continue
            key = (v.m_Texture.file_id, v.m_Texture.path_id, t.m_Name)
            if key not in texcache:
                fn = "tex/%d.png" % len(texcache)
                try:
                    im = t.image.convert("RGBA")
                    if max(im.size) > 1024:
                        im.thumbnail((1024, 1024))
                    im.save(OUT + "/" + fn)
                    texcache[key] = fn
                except Exception:
                    texcache[key] = None
            sc = v.m_Scale; of = v.m_Offset
            return texcache[key], (sc.x, sc.y), (of.x, of.y)
    return None, (1, 1), (0, 0)

def color_de(mat):
    if "Water" in mat.m_Name or "Acqua" in mat.m_Name or "Sea" in mat.m_Name:
        return [0.32, 0.62, 0.78, 1.0]
    cols = dict((k, v) for k, v in mat.m_SavedProperties.m_Colors)
    for k in ["_BaseColor", "_Color", "_MainColor", "_Tint"]:
        if k in cols:
            c = cols[k]; return [c.r, c.g, c.b, 1.0]
    return [1, 1, 1, 1]

# ---------------------------------------------------------------- recorrido
grupos = {}  # material key -> dict(pos, uv, idx, tex, color)
colisiones = []
col_tris = []  # triángulos de mundo de los colliders sólidos (no triggers)
terrenos = []
stats = {"mallas": 0, "omitidas": 0}
OMIT = {}

def add_geom(matkey, tex, uvsc, uvof, color, V, UV, I):
    g = grupos.setdefault(matkey, {"pos": [], "uv": [], "idx": [], "tex": tex, "color": color, "n": 0})
    base = g["n"]
    g["pos"].append(V); g["uv"].append(UV * np.array(uvsc) + np.array(uvof)); g["idx"].append(I + base); g["n"] += len(V)

def huella(V, M):
    # polígono convexo de la proyección cenital
    W = (M[:3, :3] @ V.T).T + M[:3, 3]
    pts = np.stack([W[:, 0], -W[:, 2]], 1)
    from scipy.spatial import ConvexHull
    try:
        h = ConvexHull(pts)
        return pts[h.vertices].tolist(), float(W[:, 1].min()), float(W[:, 1].max())
    except Exception:
        return None, 0, 0

def walk(t, M_parent, activo):
    g = t.m_GameObject.read()
    act = activo and bool(g.m_IsActive)
    M = M_parent @ trs(t)
    if act:
        mf = comp(g, "MeshFilter"); mr = comp(g, "MeshRenderer")
        if mf and mr and mr.m_Enabled and mf.m_Mesh.path_id:
            try:
                try:
                    mesh = mf.m_Mesh.read()
                    h = MeshHandler(mesh); h.process()
                    V = np.array(h.m_Vertices, dtype=np.float64)
                    UV = np.array(h.m_UV0 if h.m_UV0 else [(0, 0)] * len(V), dtype=np.float64)
                    tris = h.get_triangles()
                except Exception as ex0:
                    if "default resources" not in str(ex0):
                        raise
                    # 1.4.2: malla integrada de Unity (Cube) que no viene en los bundles: se reconstruye (cubo 1x1x1, UV por cara)
                    cu = [(-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5)]
                    caras = [(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)]
                    V = np.array([cu[i] for c_ in caras for i in c_], dtype=np.float64)
                    UV = np.array([(0,0),(0,1),(1,1),(1,0)] * 6, dtype=np.float64)
                    tris = [[k * 4 + d for k in range(6) for d in (0, 1, 2, 0, 2, 3)]]
                    print("cubo de sustitución", g.m_Name)
                W = (M[:3, :3] @ V.T).T + M[:3, 3]
                flip = np.linalg.det(M[:3, :3]) < 0
                for si, tri in enumerate(tris):
                    if si >= len(mr.m_Materials):
                        break
                    try:
                        mat = mr.m_Materials[si].read()
                    except Exception:
                        continue
                    if any(s in mat.m_Name for s in SKIP_MAT):
                        stats["omitidas"] += 1; OMIT.setdefault(mat.m_Name,[0,g.m_Name])[0]+=1; continue
                    I = np.array(tri, dtype=np.int64).reshape(-1, 3)
                    if flip:
                        I = I[:, ::-1]
                    tex, sc, of = tex_de(mat)
                    info_mat(mat)
                    add_geom(mat.m_Name + "|" + str(tex), tex, sc, of, color_de(mat), W, UV, I.reshape(-1))
                stats["mallas"] += 1
            except Exception as ex:
                print("malla err", g.m_Name, ex)
        for cn in ("MeshCollider", "BoxCollider"):
            c = comp(g, cn)
            if c is None or not c.m_Enabled or getattr(c, "m_IsTrigger", False):
                continue
            try:
                if cn == "BoxCollider":
                    cx, cy, cz = c.m_Center.x, c.m_Center.y, c.m_Center.z; sx, sy, sz = c.m_Size.x / 2, c.m_Size.y / 2, c.m_Size.z / 2
                    V = np.array([[cx + a * sx, cy + b * sy, cz + d * sz] for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)])
                    I = np.array([0,1,3,0,3,2, 4,6,7,4,7,5, 0,4,5,0,5,1, 2,3,7,2,7,6, 0,2,6,0,6,4, 1,5,7,1,7,3])
                else:
                    mesh = c.m_Mesh.read(); h = MeshHandler(mesh); h.process(); V = np.array(h.m_Vertices)
                    I = np.concatenate([np.array(t) for t in h.get_triangles()])
                W = (M[:3, :3] @ V.T).T + M[:3, 3]
                if W[:, 1].max() - W[:, 1].min() > 0.8:
                    col_tris.append(W[I.reshape(-1, 3)].reshape(-1, 9))
                    # piezas conexas (cada árbol, roca o muro por separado) -> envolvente convexa en planta
                    T3 = I.reshape(-1, 3)
                    key = np.round(V, 3); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1)
                    par = list(range(inv.max() + 1))
                    def f(x):
                        while par[x] != x:
                            par[x] = par[par[x]]; x = par[x]
                        return x
                    for a_, b_, c_ in T3:
                        ra, rb, rc = f(inv[a_]), f(inv[b_]), f(inv[c_]); par[rb] = ra; par[f(rc)] = ra
                    comp_v = {}
                    for vi in range(len(V)):
                        comp_v.setdefault(f(inv[vi]), []).append(vi)
                    from scipy.spatial import ConvexHull
                    for vs in comp_v.values():
                        P3 = W[vs]
                        if P3[:, 1].max() - P3[:, 1].min() < 0.8 or len(vs) < 3:
                            continue
                        pts = P3[:, [0, 2]]
                        try:
                            hh = ConvexHull(pts)
                        except Exception:
                            continue
                        if hh.volume > 2500:
                            continue
                        colisiones.append({"poly": pts[hh.vertices].tolist(), "y0": float(P3[:, 1].min()), "y1": float(P3[:, 1].max()), "n": g.m_Name})
            except Exception as ex:
                pass
        ter = comp(g, "Terrain")
        if ter is not None and ter.m_Enabled:   # 1.4: también los terrenos sin capas (Magnolia, Costa Linda, Mirasilva): suelo de hierba plano
            terrenos.append((g.m_Name, ter, M.copy()))
    for ch in t.m_Children:
        walk(ch.read(), M, act)

root = env.container[guid].read()
walk(comp(root, "Transform"), np.eye(4), True)
print("OMITIDAS", OMIT)
print("mallas", stats, "grupos", len(grupos), "colisiones", len(colisiones), "terrenos", len(terrenos))

# ---------------------------------------------------------------- terrenos (heightmap + splat original)
alturas = []
for nombre, ter, M in terrenos:
    try:
        td = ter.m_TerrainData.read()
        hm = td.m_Heightmap
        res = hm.m_Resolution
        H = np.array(hm.m_Heights, dtype=np.float64).reshape(res, res) / 32766.0
        sx, sy, sz = hm.m_Scale.x * (res - 1), hm.m_Scale.y, hm.m_Scale.z * (res - 1)
        org = M[:3, 3]
        # textura: mezcla de las capas originales por sus alphamaps
        sd = td.m_SplatDatabase
        layers = []
        for lr in sd.m_TerrainLayers:
            try:
                L = lr.read(); im = L.m_DiffuseTexture.read().image.convert("RGB")
                layers.append((np.asarray(im.resize((256, 256)), dtype=np.float32), L.m_TileSize.x, L.m_TileSize.y))
            except Exception:
                layers.append(None)
        TEXRES = 1024
        alb = np.zeros((TEXRES, TEXRES, 3), np.float32); wsum = np.zeros((TEXRES, TEXRES, 1), np.float32)
        li = 0
        for at in sd.m_AlphaTextures:
            a = np.asarray(at.read().image.convert("RGBA").resize((TEXRES, TEXRES)), dtype=np.float32) / 255.0
            for ch in range(4):
                if li < len(layers) and layers[li] is not None:
                    L, tx, tz = layers[li]
                    # mosaico de la capa a su tamaño de tesela
                    reps_x = max(1, int(round(sx / max(tx, 0.1)))); reps_z = max(1, int(round(sz / max(tz, 0.1))))
                    tile = np.tile(L, (reps_z, reps_x, 1))
                    tile = np.asarray(Image.fromarray(tile.astype(np.uint8)).resize((TEXRES, TEXRES)), dtype=np.float32)
                    w = a[:, :, ch:ch + 1]
                    alb += tile * w; wsum += w
                li += 1
        if not len(sd.m_TerrainLayers):   # 1.4: terreno sin capas: el shader original pinta hierba; se usa el verde del suelo con un poco de ruido
            rng = np.random.default_rng(5)
            alb = np.ones((TEXRES, TEXRES, 3), np.float32) * np.array([0.457, 0.551, 0.157], np.float32) * 255.0
            alb *= (1.0 + (rng.random((TEXRES // 16, TEXRES // 16, 1)).repeat(16, 0).repeat(16, 1) - 0.5) * 0.12); wsum = np.ones((TEXRES, TEXRES, 1), np.float32)
        alb = alb / np.maximum(wsum, 1e-3)
        fn = "tex/terreno_%s_%d.png" % (nombre.replace(" ", "_"), len(alturas))
        Image.fromarray(np.clip(alb, 0, 255).astype(np.uint8)).save(OUT + "/" + fn)
        # malla del terreno (reducida)
        step = max(1, res // 129)
        idx = np.arange(0, res, step)
        gx, gz = np.meshgrid(idx, idx)
        Vt = np.stack([org[0] + gx / (res - 1) * sx, org[1] + H[gz, gx] * sy, org[2] + gz / (res - 1) * sz], -1).reshape(-1, 3)
        UVt = np.stack([gx / (res - 1), gz / (res - 1)], -1).reshape(-1, 2)
        n = len(idx); I = []
        for zz in range(n - 1):
            for xx in range(n - 1):
                a0 = zz * n + xx; b0 = a0 + 1; c0 = a0 + n; d0 = c0 + 1
                I += [a0, c0, b0, b0, c0, d0]
        add_geom("terreno|" + fn, fn, (1, 1), (0, 0), [1, 1, 1, 1], Vt, UVt, np.array(I))
        alturas.append({"org": org.tolist(), "tam": [sx, sy, sz], "res": res, "archivo": "alt_%d.npy" % len(alturas)})
        np.save(OUT + "/alt_%d.npy" % (len(alturas) - 1), H.astype(np.float32))
    except Exception as ex:
        print("terreno err", nombre, ex)

# ---------------------------------------------------------------- glTF
buf = bytearray(); bviews = []; accs = []; meshes_prims = []; mats = []; texs = []; imgs = []; img_idx = {}
def add_view(data, target=None):
    while len(buf) % 4: buf.append(0)
    off = len(buf); buf.extend(data)
    v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
    if target: v["target"] = target
    bviews.append(v); return len(bviews) - 1
allmin = np.array([1e9] * 3); allmax = -allmin
for k, gdat in grupos.items():
    Vp = np.concatenate(gdat["pos"]).astype(np.float32)
    UVp = np.concatenate(gdat["uv"]).astype(np.float32)
    Ip = np.concatenate(gdat["idx"]).astype(np.uint32)
    if len(Ip) == 0: continue
    allmin = np.minimum(allmin, Vp.min(0)); allmax = np.maximum(allmax, Vp.max(0))
    vp = add_view(Vp.tobytes(), 34962); accs.append({"bufferView": vp, "componentType": 5126, "count": len(Vp), "type": "VEC3", "min": Vp.min(0).tolist(), "max": Vp.max(0).tolist()}); ap = len(accs) - 1
    UVp[:, 1] = 1.0 - UVp[:, 1]
    vu = add_view(UVp.tobytes(), 34962); accs.append({"bufferView": vu, "componentType": 5126, "count": len(UVp), "type": "VEC2"}); au = len(accs) - 1
    vi = add_view(Ip.tobytes(), 34963); accs.append({"bufferView": vi, "componentType": 5125, "count": len(Ip), "type": "SCALAR"}); ai = len(accs) - 1
    mat = {"name": k.split("|")[0], "pbrMetallicRoughness": {"baseColorFactor": gdat["color"], "metallicFactor": 0.0, "roughnessFactor": 1.0}, "doubleSided": True, "alphaMode": "MASK", "alphaCutoff": 0.4}
    if gdat["tex"]:
        if gdat["tex"] not in img_idx:
            imgs.append({"uri": gdat["tex"]}); texs.append({"source": len(imgs) - 1, "sampler": 0}); img_idx[gdat["tex"]] = len(texs) - 1
        mat["pbrMetallicRoughness"]["baseColorTexture"] = {"index": img_idx[gdat["tex"]]}
    mats.append(mat)
    meshes_prims.append({"attributes": {"POSITION": ap, "TEXCOORD_0": au}, "indices": ai, "material": len(mats) - 1})
gl = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
      "meshes": [{"primitives": meshes_prims}], "materials": mats, "textures": texs, "images": imgs,
      "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
      "buffers": [{"uri": "mapa.bin", "byteLength": len(buf)}], "bufferViews": bviews, "accessors": accs}
open(OUT + "/mapa.bin", "wb").write(buf)
json.dump(gl, open(OUT + "/mapa.gltf", "w"))
json.dump(matinfo, open(OUT + "/materiales.json", "w"))
np.save(OUT + "/col_tris.npy", np.concatenate(col_tris).astype(np.float32) if col_tris else np.zeros((0, 9), np.float32))
json.dump({"min": allmin.tolist(), "max": allmax.tolist(), "colisiones": colisiones, "alturas": alturas}, open(OUT + "/datos.json", "w"))
print("glTF listo", len(meshes_prims), "primitivas", round(len(buf) / 1e6, 1), "MB", "bounds", allmin.round(1).tolist(), allmax.round(1).tolist())
