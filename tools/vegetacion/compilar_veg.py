# Compila la vegetación original de cada zona para el juego: texturas de hierba/flores, árboles pre-renderizados
import json, os, shutil, subprocess, random
import numpy as np
from PIL import Image
G='/home/claude/animonsurvivor/'; V='/home/claude/vegtools/'
GODOT='/home/claude/godot/Godot_v4.3-stable_linux.x86_64'
random.seed(3)
trab=[]; arbol_alto={}
for z in ['ruta1','ruta5','ruta14','ruta18']:
    d=json.load(open(V+z+'/vegetacion.json'))
    for k,a in d['arbol_def'].items():
        if a['malla'] and k not in arbol_alto:
            vs=np.array([[float(x) for x in l.split()[1:4]] for l in open(V+z+'/mallas/%s.obj'%a['malla']) if l.startswith('v ')])
            arbol_alto[k]=(float(vs[:,1].max()-vs[:,1].min()), float(max(vs[:,0].max()-vs[:,0].min(), vs[:,2].max()-vs[:,2].min())))
            trab.append({'nombre':k,'obj':V+z+'/mallas/%s.obj'%a['malla'],'tex':V+z+'/tex/%s.png'%a['tex'][0] if a['tex'] else '','elev':30,'tam':320,'recorte':True})
os.makedirs('/tmp/arboles',exist_ok=True)
json.dump(trab,open('/tmp/arb.json','w'))
subprocess.run(['xvfb-run','-a','-s','-screen 0 640x480x24',GODOT,'--path','/home/claude/fxtools/render3d','--rendering-driver','opengl3','-s','render.gd','--','/tmp/arb.json','/tmp/arboles'],capture_output=True,timeout=300)
for z in ['ruta1','ruta5','ruta14','ruta18']:
    d=json.load(open(V+z+'/vegetacion.json'))
    dst=G+'assets/mapas/%s/veg/'%z
    if os.path.exists(dst): shutil.rmtree(dst)
    os.makedirs(dst)
    out={'detalles':{},'arboles':{},'arbol_tam':{},'objetos':d['objetos'],'gris':[]}
    suelo=np.array(Image.open('/tmp/zona_%s.png'%z).convert('RGB'))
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
# props originales
pd=G+'assets/props/'; os.makedirs(pd,exist_ok=True)
for n in ['fuente_centro','fuente_norte','fuente_sur','bomba','ventilador']:
    im=Image.open(V+'props/%s.png'%n).convert('RGBA')
    if n=='cristal_no':
        # cristal de anivita: la malla se pinta en blanco y se tiñe con el color de la anivita
        a=np.array(im).astype(float); h=a.shape[0]
        for y in range(h):
            k=0.65+0.45*(1-y/h); a[y,:,0]*=0.55*k; a[y,:,1]*=0.95*k; a[y,:,2]*=1.0*k
        im=Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA')
    im.thumbnail((160,160),Image.LANCZOS); im.save(pd+n+'.png')
print('props ok')
