# Uso: compilar_veg_zonas.py magnolia1 magnolia2 ...
# Compila la vegetación original de cada zona para el juego: texturas de hierba/flores, árboles pre-renderizados
import json, os, shutil, subprocess, random, sys
import numpy as np
from PIL import Image
G='/home/claude/animonsurvivor/'; V='/tmp/vegm_'
GODOT='/home/claude/godot/Godot_v4.3-stable_linux.x86_64'
random.seed(3)
ZONAS = sys.argv[1:]   # 1.4: zonas hechas con veg.py en /tmp/vegm_<id> (Magnolia, Costa Linda, Mirasilva)
Image.MAX_IMAGE_PIXELS = None
def suelo_de(z):
    mj = json.load(open(G + 'assets/mapas/%s/mapa.json' % z)); im = Image.new('RGB', (mj['ancho'], mj['alto']))
    for n, x, y in mj['teselas']: im.paste(Image.open(G + 'assets/mapas/%s/%s' % (z, n)).convert('RGB'), (x, y))
    return np.array(im)
trab=[]; arbol_alto={}
for z in ZONAS:
    d=json.load(open(V+z+'/vegetacion.json'))
    for k,a in d['arbol_def'].items():
        if a['malla'] and k not in arbol_alto:
            vs=np.array([[float(x) for x in l.split()[1:4]] for l in open(V+z+'/mallas/%s.obj'%a['malla']) if l.startswith('v ')])
            arbol_alto[k]=(float(vs[:,1].max()-vs[:,1].min()), float(max(vs[:,0].max()-vs[:,0].min(), vs[:,2].max()-vs[:,2].min())))
            trab.append({'nombre':k,'obj':V+z+'/mallas/%s.obj'%a['malla'],'tex':V+z+'/tex/%s.png'%a['tex'][0] if a['tex'] else '','elev':30,'tam':320,'recorte':True})
os.makedirs('/tmp/arboles',exist_ok=True)
json.dump(trab,open('/tmp/arb.json','w'))
subprocess.run(['xvfb-run','-a','-s','-screen 0 640x480x24',GODOT,'--path','/home/claude/fxtools/render3d','--rendering-driver','opengl3','-s','render.gd','--','/tmp/arb.json','/tmp/arboles'],capture_output=True,timeout=300)
for z in ZONAS:
    d=json.load(open(V+z+'/vegetacion.json'))
    dst=G+'assets/mapas/%s/veg/'%z
    if os.path.exists(dst): shutil.rmtree(dst)
    os.makedirs(dst)
    out={'detalles':{},'arboles':{},'arbol_tam':{},'objetos':d['objetos'],'gris':[]}
    suelo=suelo_de(z)
    for tx,lista in d['detalles'].items():
        im=Image.open(V+z+'/tex/%s.png'%tx).convert('RGBA')
        a=np.array(im).astype(float); vis=a[...,3]>64
        sat=(a[...,:3].max(2)-a[...,:3].min(2))[vis].mean()/255 if vis.any() else 0
        gris=sat<0.08
        if gris:
            # hierba en gris: el original la tiñe con el color del terreno; se aclara para que destaque
            a[...,:3]=np.clip(a[...,:3]*1.25,0,255); im=Image.fromarray(a.astype(np.uint8),'RGBA'); out['gris'].append(tx)
        if max(im.size)>128: im.thumbnail((128,128),Image.LANCZOS)
        im.save(dst+tx+'.png')
        L=[]
        for it in lista:
            x,y=int(min(suelo.shape[1]-1,max(0,it[0]))),int(min(suelo.shape[0]-1,max(0,it[1])))
            c=suelo[y,x]/255.0 if gris else np.array([1,1,1])
            L.append(it+[round(float(c[0]),2),round(float(c[1]),2),round(float(c[2]),2)])
        out['detalles'][tx]=L
    for k,lista in d['arboles'].items():
        if not os.path.exists('/tmp/arboles/%s.png'%k): continue
        shutil.copy('/tmp/arboles/%s.png'%k, dst+k+'.png')
        out['arboles'][k]=lista; out['arbol_tam'][k]=arbol_alto[k]
    json.dump(out,open(G+'assets/mapas/%s/vegetacion.json'%z,'w'))
    print(z,{k:len(v) for k,v in out['detalles'].items()},{k:len(v) for k,v in out['arboles'].items()},out['arbol_tam'])
