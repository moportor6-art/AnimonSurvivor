# Rejilla de alturas/agua de un mapa exportado (para elegir zona y crear colisiones)
import json, sys, numpy as np, subprocess, os
from PIL import Image
D=sys.argv[1]; x0,z0,x1,z1,cel=[float(v) for v in sys.argv[2:7]]
g=json.load(open(D+"/mapa.gltf")); buf=open(D+"/mapa.bin","rb").read()
def acc(i, dt, n):
    a=g["accessors"][i]; v=g["bufferViews"][a["bufferView"]]
    return np.frombuffer(buf, dtype=dt, count=a["count"]*n, offset=v["byteOffset"]).reshape(-1,n) if n>1 else np.frombuffer(buf, dtype=dt, count=a["count"], offset=v["byteOffset"])
T=[];F=[]
for mat,p in zip(g["materials"], g["meshes"][0]["primitives"]):
    V=acc(p["attributes"]["POSITION"],np.float32,3); I=acc(p["indices"],np.uint32,1).reshape(-1,3)
    agua=1 if any(k in mat["name"] for k in ("Water","Acqua","Sea")) else 0
    if "Vegetation" in mat["name"] or "Lampione" in mat["name"] or "Alpha" in mat["name"]: agua=2  # decoración: no cuenta como suelo
    T.append(V[I].reshape(-1,9)); F.append(np.full(len(I),agua,np.uint8))
T=np.concatenate(T).astype(np.float32); F=np.concatenate(F)
keep=F!=2; T=T[keep]; F=F[keep]
T.tofile("/tmp/tris.bin"); F.tofile("/tmp/flags.bin")
W=int((x1-x0)/cel); H=int((z1-z0)/cel)
subprocess.run(["/home/claude/bake/c/raster","/tmp/tris.bin","/tmp/flags.bin",str(len(F)),str(x0),str(z0),str(cel),str(W),str(H),"/tmp/h.bin","/tmp/w.bin"],check=True)
h=np.fromfile("/tmp/h.bin",np.float32).reshape(H,W); w=np.fromfile("/tmp/w.bin",np.uint8).reshape(H,W)
np.save(D+"/rejilla_h.npy",h); np.save(D+"/rejilla_w.npy",w)
vis=np.where(h>-1e8,(h-h[h>-1e8].min())/(np.ptp(h[h>-1e8])+1e-6)*230+25,0).astype(np.uint8)
rgb=np.stack([vis,vis,vis],-1); rgb[w==1]=[60,120,220]
Image.fromarray(rgb).save(D+"/rejilla.png"); print(W,H, np.percentile(h[h>-1e8],[5,50,95]))
