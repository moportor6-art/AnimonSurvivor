# Pre-renderiza modelos originales (fuentes de recuperación, props del Holoken) a sprites para el survivor
import sys, json, os, subprocess
sys.argv=['x']
exec(open('/home/claude/bake/explore.py').read().split('if __name__')[0])
import UnityPy
import numpy as np
from PIL import Image
OUT='/home/claude/vegtools/props/'; os.makedirs(OUT,exist_ok=True)
R='Assets/Props/'
PROPS=[
 ('fuente_centro',R+'Fontanelle di Recupero/Centre/Models/SM_Fontanella_Centre.fbx',R+'Fontanelle di Recupero/Centre/Materials/M_Fontanella_Centre.mat'),
 ('fuente_norte',None,R+'Fontanelle di Recupero/North/Materials/M_Fontanella_North.mat'),
 ('fuente_sur',R+'Fontanelle di Recupero/Sud/Models/SM_Fontanella_South.fbx',R+'Fontanelle di Recupero/Sud/Texture/T_Fontanella_South.png'),
 ('bomba',R+'Holoken_Props/Models/SM_Potere_Holoken_Fuoco_FruitBomb.fbx',R+'Holoken_Props/Textures/T_Holoken_Props_Fire.png'),
 ('ventilador',R+'Holoken_Props/Models/SM_Potere_Holoken_Aura_Ventola.fbx',R+'Holoken_Props/Textures/T_Holoken_Props_Ventola_Aura.png'),
 ('cristal',R+'Holoken_Props/Models/SM_Holo_Geo.fbx',R+'Holoken_Props/Materials/M_Anivite_Crystal.mat'),
]
ks=[k for k in keys if isinstance(k,str)]
nf=[k for k in ks if 'Fontanelle di Recupero/North' in k and k.endswith('.fbx')]
print('norte fbx',nf)
trab=[]
for n,fbx,tx in PROPS:
    if fbx is None: fbx=nf[0] if nf else None
    if fbx is None: continue
    env=UnityPy.load(*bundles(fbx))
    meshes=[o.read() for o in env.objects if o.type.name=='Mesh']
    me=max(meshes,key=lambda m_: len(m_.export())) if meshes else None
    if me is None: print('sin malla',n); continue
    open(OUT+n+'.obj','w').write(me.export())
    tpath=None
    env2=UnityPy.load(*bundles(tx))
    if tx.endswith('.png'):
        t=[o.read() for o in env2.objects if o.type.name=='Texture2D']
        t=[x for x in t if x.m_Name==os.path.basename(tx)[:-4]] or t
    else:
        mat=[o.read() for o in env2.objects if o.type.name=='Material' and o.read().m_Name==os.path.basename(tx)[:-4]]
        t=[]
        if mat:
            for k,v in mat[0].m_SavedProperties.m_TexEnvs:
                if v.m_Texture.m_PathID and any(w in k.lower() for w in ['main','base','albedo','tex']):
                    try: t=[v.m_Texture.read()]; break
                    except Exception: pass
    if t:
        tpath=OUT+n+'_tex.png'; t[0].image.save(tpath)
    print(n, me.m_Name, 'tex', t[0].m_Name if t else None)
    trab.append({'nombre':n,'obj':OUT+n+'.obj','tex':tpath or '','elev':40,'tam':256,'recorte':False})
json.dump(trab,open('/tmp/props.json','w'))
subprocess.run(['xvfb-run','-a','-s','-screen 0 640x480x24','/home/claude/godot/Godot_v4.3-stable_linux.x86_64','--path','/home/claude/fxtools/render3d','--rendering-driver','opengl3','-s','render.gd','--','/tmp/props.json',OUT],capture_output=True,timeout=300)
print(sorted(os.listdir(OUT)))
