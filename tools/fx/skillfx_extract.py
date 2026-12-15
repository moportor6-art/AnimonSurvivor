# Extrae las animaciones de skills (prefabs de partículas de Unity) a un JSON de emisores + texturas
import sys, json, os, math, UnityPy, collections, time
sys.argv=['x']
exec(open('/home/claude/bake/explore.py').read().split('if __name__')[0])
OUT='/home/claude/extract/skillfx/'; os.makedirs(OUT+'tex',exist_ok=True)
res=json.load(open('/home/claude/extract/skill_anim.json'))
need=json.load(open('/home/claude/extract/skill_bundles.json'))
SOLO=os.environ.get('SOLO')
if SOLO:
    res={k:v for k,v in res.items() if SOLO in v['anim']}
    need=sorted(set(sum([bundles(v['anim']) for v in res.values()],[])))
t=time.time()
env=UnityPy.load(*need)
print('cargado',len(need),'en',round(time.time()-t),'s'); sys.stdout.flush()
cont={}
for v in res.values():
    if v['guid'] in env.container: cont[v['anim']]=env.container[v['guid']]
print('prefabs',len(cont))
def curva(c, escala=1.0):
    # MinMaxCurve -> {min,max, curva:[(t,v)...] normalizada}
    st=c.get('minMaxState',0); s=c.get('scalar',1.0)*escala; mn=c.get('minScalar',s)*escala
    def keys(k):
        ks=k.get('m_Curve',[]) if isinstance(k,dict) else []
        return [(round(x['time'],3),round(x['value'],4)) for x in ks]
    if st==0: return {'min':s,'max':s}
    if st==3: return {'min':mn,'max':s}
    if st==1: return {'min':s,'max':s,'curva':keys(c.get('maxCurve',{}))}
    if st==2: return {'min':s,'max':s,'curva':keys(c.get('maxCurve',{})),'curva_min':keys(c.get('minCurve',{}))}
    return {'min':s,'max':s}
def col(c): return [round(c['r'],3),round(c['g'],3),round(c['b'],3),round(c['a'],3)]
def grad(g):
    n=g.get('m_NumColorKeys',2); na=g.get('m_NumAlphaKeys',2)
    cs=[(round(g['ctime%d'%i]/65535,3),col(g['key%d'%i])[:3]) for i in range(n)]
    al=[(round(g['atime%d'%i]/65535,3),round(g['key%d'%i]['a'],3)) for i in range(na)]
    return {'c':cs,'a':al}
def mmgrad(c):
    st=c.get('minMaxState',0)
    if st==0: return {'color':col(c['maxColor'])}
    if st==2: return {'color':col(c['minColor']),'color2':col(c['maxColor'])}
    if st in(1,4): return {'grad':grad(c['maxGradient'])}
    if st==3: return {'grad':grad(c['maxGradient']),'grad2':grad(c['minGradient'])}
    return {'color':[1,1,1,1]}
texs={}
def textura(mat):
    tt=mat.read_typetree()
    envs=dict((k,v) for k,v in tt['m_SavedProperties']['m_TexEnvs'])
    for k in ['_MainTex','_BaseMap','_MainTexture','_Texture','_TextureSample0','_Albedo','_Mask']:
        if k in envs and envs[k]['m_Texture']['m_PathID']:
            try:
                tex=mat.assets_file.files.get(None) if False else None
            except: pass
            pp=envs[k]['m_Texture']
            try:
                to=mat.read().m_SavedProperties
            except: pass
            return pp, k, tt
    return None, None, tt
def resolver(obj, ptr):
    try:
        return obj.assets_file.get_objects if False else ptr
    except: return None
def leer_tex(owner, pptr):
    # resuelve un PPtr desde el objeto dueño
    try:
        from UnityPy.classes import PPtr
        p=PPtr(owner.assets_file) if False else None
    except: pass
    return None
salida={}; nemi=0; fallos=collections.Counter()
for path,obj in cont.items():
    try:
        go=obj.read()
    except Exception as e:
        fallos['raiz']+=1; continue
    emis=[]
    def visitar(tr, pos, activo, prof):
        g=tr.m_GameObject.read()
        act=activo and bool(g.m_IsActive)
        lp=tr.m_LocalPosition; p=(pos[0]+lp.x,pos[1]+lp.y,pos[2]+lp.z)
        ps=None; rend=None
        for c in g.m_Component:
            co=c.component if hasattr(c,'component') else c
            tn=co.type.name
            if tn=='ParticleSystem': ps=co.read_typetree()
            elif tn=='ParticleSystemRenderer': rend=co
        if ps and act:
            e={'nombre':g.m_Name,'pos':[round(x,3) for x in p],'prof':prof}
            I=ps['InitialModule']
            e['duracion']=ps['lengthInSec']; e['loop']=ps['looping']; e['retardo']=curva(ps['startDelay'])
            e['vida']=curva(I['startLifetime']); e['vel']=curva(I['startSpeed']); e['tam']=curva(I['startSize'])
            e['color']=mmgrad(I['startColor']); e['max']=I['maxNumParticles']; e['gravedad']=curva(I['gravityModifier'])
            e['rot']=curva(I['startRotation'])
            E=ps['EmissionModule']; e['tasa']=curva(E['rateOverTime'])
            e['rafagas']=[{'t':b['time'],'n':curva(b['countCurve'])['max'] if 'countCurve' in b else b.get('minCount',1),'ciclos':b.get('cycleCount',1),'intervalo':b.get('repeatInterval',0)} for b in E.get('m_Bursts',[])]
            S=ps['ShapeModule']; e['forma']={'activa':S['enabled'],'tipo':S['type'],'radio':S.get('radius',{}).get('value',S.get('radius',1)) if isinstance(S.get('radius'),dict) else S.get('radius',1),'angulo':S.get('angle',25),'escala':[S.get('m_Scale',{}).get('x',1),S.get('m_Scale',{}).get('y',1)] if isinstance(S.get('m_Scale'),dict) else [1,1]}
            C=ps['ColorModule']; e['col_vida']=mmgrad(C['gradient']) if C['enabled'] else None
            Z=ps['SizeModule']; e['tam_vida']=curva(Z['curve']) if Z['enabled'] else None
            U=ps['UVModule']; e['uv']={'x':U['tilesX'],'y':U['tilesY'],'ciclos':U.get('cycles',1),'fila':U.get('animationType',0),'frame':curva(U['frameOverTime'])} if U['enabled'] else None
            R=ps['RotationModule']; e['rot_vida']=curva(R['curve']) if R['enabled'] else None
            V=ps['VelocityModule']; e['vel_extra']=[curva(V['x'])['max'],curva(V['y'])['max']] if V['enabled'] else None
            F=ps['ForceModule']; e['fuerza']=[curva(F['x'])['max'],curva(F['y'])['max']] if F['enabled'] else None
            # material / textura
            e['tex']=None; e['aditivo']=False
            if rend:
                rt=rend.read_typetree(); e['modo_render']=rt.get('m_RenderMode',0)
                try:
                    r=rend.read(); mats=[mm for mm in r.m_Materials if mm.m_PathID]
                    if mats:
                        mat=mats[0].read(); mtt=mat.object_reader.read_typetree()
                        e['material']=mtt['m_Name']
                        envs=dict((k,v) for k,v in mtt['m_SavedProperties']['m_TexEnvs'])
                        fl=dict((k,v) for k,v in mtt['m_SavedProperties']['m_Floats'])
                        cl=dict((k,v) for k,v in mtt['m_SavedProperties']['m_Colors'])
                        e['aditivo']= fl.get('_DstBlend',0)==1 or 'add' in mtt['m_Name'].lower() or fl.get('_Blend',0)==2
                        for ck in ['_TintColor','_BaseColor','_Color','_MainColor','_EmissionColor']:
                            if ck in cl: e['tinte']=col(cl[ck]); break
                        cand=[(k,v.m_Texture) for k,v in mat.m_SavedProperties.m_TexEnvs if v.m_Texture.m_PathID]
                        cand.sort(key=lambda kv: 0 if any(w in kv[0].lower() for w in ['main','base','albedo']) else (2 if any(w in kv[0].lower() for w in ['noise','dissolve','distort','flow','normal','mask']) else 1))
                        for k,ptr in cand[:1]:
                            to=ptr.read(); nm=to.m_Name
                            if nm not in texs:
                                im=to.image
                                if im.width>2048 or im.height>2048: im.thumbnail((2048,2048))
                                im.save(OUT+'tex/%s.png'%nm); texs[nm]=im.size
                            e['tex']=nm
                    else:
                        e['sin_material']=True
                except Exception as ex:
                    fallos['mat:'+type(ex).__name__]+=1
            emis.append(e)
        for ch in tr.m_Children:
            try: visitar(ch.read(), p, act, prof+1)
            except Exception as ex: fallos['hijo']+=1
    try:
        tr=None
        for c in go.m_Component:
            co=c.component if hasattr(c,'component') else c
            if co.type.name=='Transform': tr=co.read()
        visitar(tr,(0,0,0),True,0)
    except Exception as ex:
        fallos['visit:'+str(ex)[:40]]+=1
    salida[path]=emis; nemi+=len(emis)
json.dump(salida,open(OUT+('solo.json' if SOLO else 'skillfx.json'),'w'),ensure_ascii=False,indent=0 if SOLO else None)
print('prefabs',len(salida),'emisores',nemi,'texturas',len(texs)); print(fallos.most_common(10))
