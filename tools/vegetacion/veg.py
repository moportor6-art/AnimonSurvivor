# Vegetación original de una zona: hierba/flores/trigo de los detalles del Terrain (cobertura por parche),
# árboles del TreeVertexSpawner (malla de árbol instanciada en los vértices de una malla guía) y mallas de
# hierba BillboardGrass. También posiciones de objetos interactivos originales (fuentes, cristales Anivis…).
import UnityPy, sys, os, json, random, collections, hashlib
import numpy as np
sys.path.insert(0,'/home/claude/bake')
from explore import entries, keys, m, ids, AA
from UnityPy.helpers.MeshHelper import MeshHandler
P, MAPA, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
mj=json.load(open(MAPA)); x0,z0,x1,z1,PPU=mj['x0'],mj['z0'],mj['x1'],mj['z1'],mj['ppu']
os.makedirs(OUT+'/tex',exist_ok=True); os.makedirs(OUT+'/mallas',exist_ok=True)
random.seed(7)
def info(path):
    for e in entries:
        if keys[e[5]]==path:
            return ids[e[0]],[AA+"StandaloneWindows64/"+ids[entries[x][0]].split('\\')[-1] for x in m.get(e[2],[])]
guid,bs=info(P); env=UnityPy.load(*bs)
import struct
TVS=set()
for o in env.objects:
    if o.type.name=='MonoScript':
        try:
            if o.read().m_ClassName=='TreeVertexSpawner': TVS.add(o.path_id)
        except Exception: pass
def script_pid(co):
    raw=co.deref().get_raw_data()
    return struct.unpack_from('<q',raw,20)[0]
def trs(t):
    p=t.m_LocalPosition; q=t.m_LocalRotation; s=t.m_LocalScale
    x,y,z,w=q.x,q.y,q.z,q.w
    R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
    M=np.eye(4); M[:3,:3]=R@np.diag([s.x,s.y,s.z]); M[:3,3]=[p.x,p.y,p.z]; return M
def comp(g,tn):
    for c in g.m_Component:
        if c.component.type.name==tn: return c.component
    return None
def dentro(X,Z): return x0-1<=X<=x1+1 and z0-1<=Z<=z1+1
def px(X,Z): return [round(float((X-x0)*PPU),1),round(float((Z-z0)*PPU),1)]
texs={}
def guardar_tex(t):
    n=t.m_Name.replace(' ','_')
    if n not in texs:
        im=t.image
        if max(im.size)>512: im.thumbnail((512,512))
        im.save(OUT+'/tex/%s.png'%n); texs[n]=im.size
    return n
def tex_mat(mat):
    c=[(k,v.m_Texture) for k,v in mat.m_SavedProperties.m_TexEnvs if v.m_Texture.m_PathID]
    c.sort(key=lambda kv: 0 if any(w in kv[0].lower() for w in ['main','base','albedo','foliage','tex_a']) else 1)
    for k,p in c:
        try: return guardar_tex(p.read())
        except Exception: pass
    return None
mallas={}
def exportar_malla(me):
    n=me.m_Name.replace(' ','_')
    if n not in mallas:
        try: open(OUT+'/mallas/%s.obj'%n,'w').write(me.export()); mallas[n]=True
        except Exception: mallas[n]=False
    return n if mallas[n] else None
detalles=collections.defaultdict(list)   # textura -> [x,y,alto,ancho]
arboles=collections.defaultdict(list)    # clave -> [x,y,escala,rot]
arbol_def={}
objetos=[]; cnt=collections.Counter()
CLAVES={'fuente':['fontana','fountain'],'cristal':['anivis','cristall','crystal'],'bomba':['bomba','bomb'],'ventilador':['ventil'],'candado':['lucchett','padlock'],'teletransporte':['teletrasport','teleport']}
def terreno(g,M,ter):
    td=ter.m_TerrainData.read(); dd=td.object_reader.read_typetree()['m_DetailDatabase']
    hm=td.m_Heightmap; res=hm.m_Resolution
    SX=hm.m_Scale.x*(res-1); SZ=hm.m_Scale.z*(res-1); org=M[:3,3]
    if not (org[0]<x1 and org[0]+SX>x0 and org[2]<z1 and org[2]+SZ>z0): return
    pc=dd['m_PatchCount']; ns=dd['m_PatchSamples']
    protos=[]
    for p in dd['m_DetailPrototypes']:
        tx=None
        try:
            if p['prototypeTexture']['m_PathID']:
                # el PPtr del typetree se resuelve a través del objeto
                tx=None
        except Exception: pass
        protos.append(p)
    # resolver texturas de prototipo con el objeto leído
    tdo=td
    try:
        dps=tdo.m_DetailDatabase.m_DetailPrototypes
    except Exception:
        dps=[]
    nombres=[]
    for i,p in enumerate(protos):
        n=None
        try:
            if dps and dps[i].prototypeTexture.m_PathID: n=guardar_tex(dps[i].prototypeTexture.read())
            elif dps and dps[i].prototype.m_PathID:
                n=None  # mallas de detalle: se omiten (poco frecuentes)
        except Exception as ex: cnt['proto_err']+=1
        nombres.append(n)
    for pi,pa in enumerate(dd['m_Patches']):
        L=pa.get('layerIndices',[]); C=pa.get('coverage',[])
        if not L or not C: continue
        pxi=pi%pc; pzi=pi//pc
        for li,lay in enumerate(L):
            n=nombres[lay] if lay<len(nombres) else None
            if not n: continue
            p=protos[lay]; dens=float(p['density'])*float(p.get('targetCoverage',1))
            blk=C[li*ns*ns:(li+1)*ns*ns]
            for idx,cv in enumerate(blk):
                if cv<=0: continue
                if random.random() > cv/255.0*dens*0.12: continue
                sx=idx%ns; sz=idx//ns
                X=org[0]+(pxi*ns+sx+random.random())/(pc*ns)*SX
                Z=org[2]+(pzi*ns+sz+random.random())/(pc*ns)*SZ
                if not dentro(X,Z): continue
                h=random.uniform(p['minHeight'],p['maxHeight']); w=random.uniform(p['minWidth'],p['maxWidth'])
                detalles[n].append(px(X,Z)+[round(h,2),round(w,2)])
def walk(t,Mp,activo):
    g=t.m_GameObject.read(); act=activo and bool(g.m_IsActive); M=Mp@trs(t)
    if act:
        X,Y,Z=M[:3,3]
        nl=g.m_Name.lower()
        if dentro(X,Z):
            for k,ws in CLAVES.items():
                if any(w in nl for w in ws):
                    objetos.append({'tipo':k,'nombre':g.m_Name,'pos':px(X,Z)}); break
        tc=comp(g,'Terrain')
        if tc is not None:
            try: terreno(g,M,tc.read())
            except Exception as ex: cnt['ter:'+type(ex).__name__+str(ex)[:30]]+=1
        for c in g.m_Component:
            co=c.component
            if co.type.name=='MonoBehaviour':
                try:
                    if script_pid(co) not in TVS: continue
                    mb=co.read()
                    tt=co.read_typetree()
                    if not tt.get('ShouldDrawTrees',1): continue
                    me=mb.MeshToInstance.read(); mats=[mm.read() for mm in mb.MeshMaterials if mm.m_PathID]
                    nm=exportar_malla(me)
                    tx=[tex_mat(mt) for mt in mats]
                    clave='a_'+hashlib.md5((str(nm)+str(tx)).encode()).hexdigest()[:8]
                    arbol_def[clave]={'malla':nm,'tex':[x for x in tx if x],'nombre':me.m_Name}
                    mfg=mb.InstanceMesh.read()   # MeshFilter de la malla guía (dentro del prefab)
                    guia=mfg.m_Mesh.read()
                    hh=MeshHandler(guia); hh.process(); V=np.array(hh.m_Vertices)
                    tg=comp(mfg.m_GameObject.read(),'Transform').read(); MW=np.eye(4)
                    while tg is not None:
                        MW=trs(tg)@MW
                        tg=tg.m_Father.read() if tg.m_Father.m_PathID else None
                    cnt['vertices_guia']+=len(V)
                    W=(MW[:3,:3]@V.T).T+MW[:3,3]
                    esc=float(np.linalg.norm(M[:3,0])) if tt.get('UseLossyScale') else 1.0
                    for w in W:
                        if dentro(w[0],w[2]): arboles[clave].append(px(w[0],w[2])+[round(esc,3),round(random.random()*6.283,2)])
                    cnt['spawner']+=1
                except Exception as ex: cnt['tvs:'+type(ex).__name__]+=1
        mr=comp(g,'MeshRenderer'); mf=comp(g,'MeshFilter')
        if mr is not None and mf is not None and dentro(X,Z):
            try:
                mro=mr.read()
                for mp in mro.m_Materials:
                    mt=mp.read()
                    if 'BillboardGrass' in mt.m_Name or 'Grass' in mt.m_Name and 'Billboard' in mt.m_Name:
                        tx=tex_mat(mt)
                        if tx:
                            V=np.array(MeshHandler(mf.read().m_Mesh.read()).m_Vertices if False else [])
                            s=float(np.linalg.norm(M[:3,1]))
                            detalles[tx].append(px(X,Z)+[round(1.2*s,2),round(1.2*s,2)])
                        break
            except Exception as ex: cnt['mr:'+type(ex).__name__]+=1
    for ch in t.m_Children: walk(ch.read(),M,act)
root=env.container[guid].read(); walk(comp(root,'Transform').read(),np.eye(4),True)
json.dump({'detalles':detalles,'arboles':arboles,'arbol_def':arbol_def,'objetos':objetos,'tex':texs},open(OUT+'/vegetacion.json','w'),ensure_ascii=False)
print('detalles',{k:len(v) for k,v in detalles.items()}); print('arboles',{k:(arbol_def[k]['nombre'],len(v)) for k,v in arboles.items()}); print('objetos',collections.Counter(o['tipo'] for o in objetos)); print(cnt.most_common(10))
