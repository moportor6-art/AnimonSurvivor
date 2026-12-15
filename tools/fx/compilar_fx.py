# Compila las animaciones originales de skills (skillfx.json) a efectos 2D para Godot (data/skill_fx.json)
# 0.13.1: fases lanzamiento/impacto según la línea de tiempo original, mallas 3D pre-renderizadas,
# estelas, sacudidas y destellos de cámara, mallas fijas y VFX Graph aproximados.
import json, os, shutil, statistics, hashlib, subprocess, collections
import numpy as np
from PIL import Image
SRC='/home/claude/extract/skillfx/'; G='/home/claude/animonsurvivor/'
GODOT='/home/claude/godot/Godot_v4.3-stable_linux.x86_64'
fx=json.load(open(SRC+'skillfx.json')); sk=json.load(open('/home/claude/extract/skill_anim.json'))
DST=G+'assets/fx/skills/'
os.makedirs(DST,exist_ok=True)
V_LANZ=0.7; V_IMP=1.4
MAX_EMI={'lanzamiento':6,'impacto':10}; MAX_PART=28
def mm(c,k='max'): return float(c) if isinstance(c,(int,float)) else (float(c.get(k,0)) if c else 0.0)
def interp(keys,t):
    keys=sorted(keys,key=lambda k:k[0])
    if t<=keys[0][0]: return keys[0][1]
    for (t0,v0),(t1,v1) in zip(keys,keys[1:]):
        if t<=t1:
            f=(t-t0)/max(1e-6,t1-t0)
            return [a+(b-a)*f for a,b in zip(v0,v1)] if isinstance(v0,list) else v0+(v1-v0)*f
    return keys[-1][1]
def color_base(e):
    base=e['color'].get('color') or [1,1,1,1]
    if 'grad' in e['color']:
        g=e['color']['grad']; base=g['c'][0][1]+[g['a'][0][1]]
    tint=e.get('tinte') or [1,1,1,1]
    mx=max(tint[:3]) if max(tint[:3])>1 else 1
    tint=[tint[0]/mx,tint[1]/mx,tint[2]/mx,min(1,tint[3])]
    return [base[i]*tint[i] for i in range(4)]
def rampa(e, grad=None):
    c0=color_base(e)
    cv=grad or e.get('col_vida')
    if cv and 'grad' in cv:
        g=cv['grad']; ts=sorted(set([t for t,_ in g['c']]+[t for t,_ in g['a']]))
        return [[round(t,3)]+[round(c0[i]*interp(g['c'],t)[i],3) for i in range(3)]+[round(c0[3]*interp(g['a'],t),3)] for t in ts]
    return [[0]+[round(x,3) for x in c0],[0.7]+[round(x,3) for x in c0],[1]+[round(x,3) for x in c0[:3]]+[0.0]]
def n_part(e):
    n=sum(b['n']*max(1,b['ciclos']) for b in e['rafagas'])
    if mm(e['tasa'])>0: n+=mm(e['tasa'])*min(mm(e['duracion']),2.0)*(0.6 if e['tasa'].get('curva') else 1)
    return max(1,min(MAX_PART,int(round(n))))

# ---------------------------------------------------------------- mallas: trabajos de pre-render
trabajos={}
def tex_alfa(nombre):
    # las texturas sin alfa (pensadas para mezcla aditiva) pasan a alfa por luminancia antes de pintar la malla
    os.makedirs('/tmp/texalfa',exist_ok=True); dst='/tmp/texalfa/%s.png'%nombre
    if not os.path.exists(dst):
        a=np.array(Image.open(SRC+'tex/%s.png'%nombre).convert('RGBA')).astype(np.float32)
        if a[...,3].min()>=250:
            rgb=a[...,:3]; al=rgb.max(axis=2); o=np.zeros_like(a)
            o[...,:3]=np.clip(rgb/np.maximum(al,1)[...,None]*255,0,255); o[...,3]=al; a=o
        Image.fromarray(a.astype(np.uint8),'RGBA').save(dst)
    return dst
def sprite_malla(e):
    uv=e.get('uv'); celda=None
    if uv and e.get('tex'):
        fr=min(uv['x']*uv['y']-1,int(mm(uv['frame'])*uv['x']*uv['y']))
        celda=[uv['x'],uv['y'],fr]
    clave=json.dumps([e['malla'],e.get('tex'),celda,bool(e.get('aditivo'))])
    nombre='m_'+hashlib.md5(clave.encode()).hexdigest()[:10]
    if nombre not in trabajos:
        t={'nombre':nombre,'obj':SRC+'mallas/%s.obj'%e['malla'],'aditivo':bool(e.get('aditivo'))}
        if e.get('tex'): t['tex']=tex_alfa(e['tex'])
        if celda: t['celda']=celda
        trabajos[nombre]=t
    return nombre

def emisor(e, t0, tf, cx, cy):
    """Convierte un emisor original a la forma 2D. t0: inicio relativo a su fase."""
    estela=e.get('estela')
    malla=e.get('malla') and os.path.exists(SRC+'mallas/%s.obj'%e['malla'])
    modo=e.get('modo_render',0)
    tex=e.get('tex'); hcfx=tex and 'HCFX' in tex
    if modo==5 and not estela: return None
    if e.get('sin_material') and not estela: return None
    n=n_part(e)
    vida=max(0.08,mm(e['vida'])*tf)
    rafaga=sum(b['n'] for b in e['rafagas'])>0 and mm(e['tasa'])==0
    dur_em=(max(b['t']+b['intervalo']*max(0,b['ciclos']-1) for b in e['rafagas']) if rafaga else min(mm(e['duracion']),2.0))*tf
    tc=e.get('tam_vida'); curva=tc.get('curva') if tc else None
    d={'n':n,'vida':round(vida,3),'retardo':round(max(0.0,t0),3),'emision':round(dur_em,3),
       'explosivo':1.0 if rafaga and dur_em<0.05 else 0.0,
       'vel':[round(mm(e['vel'],'min')*tf**-0.5,3),round(mm(e['vel'])*tf**-0.5,3)],
       'tam':[round(mm(e['tam'],'min'),3),round(mm(e['tam']),3)],
       'curva_tam':[[round(a,3),round(b,3)] for a,b in curva] if curva else None,
       'rampa':rampa(e),'aditivo':bool(e['aditivo']),
       'radio':round(min(3.0,e['forma']['radio']*max(e['forma']['escala'])) if e['forma']['activa'] else 0.0,3),
       'off':[round(max(-2.5,min(2.5,e['pos'][0]-cx)),3),round(max(-2.5,min(2.5,-(e['pos'][1]-cy))),3)],
       'grav':round(mm(e['gravedad'])*9.8,3),'rot':[round(mm(e['rot'],'min'),3),round(mm(e['rot']),3)]}
    if modo==5 or (estela and not tex):
        # solo estela (rayos, rastros): partículas alargadas en la dirección de su velocidad
        d['tex']=(estela.get('tex') or 'estela_generica')
        anc=mm(estela['ancho']) or 1.0
        d['tam']=[round(d['tam'][0]*anc,3),round(d['tam'][1]*anc,3)]
        d['estela']=round(max(1.5,min(8.0,(mm(estela['vida']) or 0.5)*max(1.0,mm(e['vel']))*2)),2)
        if estela.get('color'): d['rampa']=rampa(e, estela['color'] if 'grad' in estela['color'] else None)
        return d
    if malla:
        d['tex']=sprite_malla(e)
        return d
    if not tex or (hcfx and not e.get('uv')): return None
    d['tex']=tex
    if estela: d['estela']=round(max(1.5,min(6.0,(mm(estela['vida']) or 0.3)*max(1.0,mm(e['vel']))*2)),2)
    uv=e.get('uv')
    if uv:
        d['hf']=uv['x']; d['vf']=uv['y']
        fr=uv['frame']; anim='curva' in fr
        d['anim']=float(uv.get('ciclos',1)) if anim else 0.0
        d['frame0']=[mm(fr,'min'),mm(fr)]
        if hcfx and uv['x']>8 and uv['x']==uv['y']:
            f=uv['x']//8
            def a8(v):
                idx=min(uv['x']*uv['y']-1,int(v*uv['x']*uv['y'])); cx_=idx%uv['x']; cy_=idx//uv['x']
                return round(((cy_//f)*8+cx_//f+0.5)/64.0,4)
            d['frame0']=[a8(d['frame0'][0]),a8(d['frame0'][1])]; d['hf']=8; d['vf']=8
            if anim: d['anim']=0.0
    return d

def suavizar_oscuros(d):
    # capas oscuras de contraste (pensadas para el fondo de batalla): más pequeñas y translúcidas en el campo
    if d.get('aditivo'): return d
    r=d['rampa']; lum=sum(sum(k[1:4])/3 for k in r)/len(r)
    if lum<0.2:
        for k in r: k[4]=round(k[4]*0.5,3)
        d['tam']=[round(d['tam'][0]*0.7,3),round(d['tam'][1]*0.7,3)]
    return d

def importancia(e): return mm(e['tam'])*n_part(e)**0.5*(1.3 if e.get('malla') else 1)

efectos={}
for path,datos in fx.items():
    nombre=path.rsplit('/',1)[1][:-7]
    emis=datos['emisores']; L=datos['linea']
    if not emis and not datos['vfx']: continue
    pos=[e['pos'] for e in emis] or [[0,0,0]]
    cx=statistics.median(p[0] for p in pos); cy=statistics.median(p[1] for p in pos)
    imp=L['impactos'][0] if L['impactos'] else None
    fases={'lanzamiento':[],'impacto':[]}
    for e in emis:
        t=e.get('activa_en',0.0)+mm(e['retardo'])
        f='lanzamiento' if (imp is not None and t < imp-0.05) else 'impacto'
        fases[f].append((t,e))
    out={}
    for f,lista in fases.items():
        if not lista: continue
        base=0.0 if f=='lanzamiento' else (imp if imp is not None else min(t for t,_ in lista))
        fin=max((t-base)+mm(e['vida'])+(min(mm(e['duracion']),2.0) if mm(e['tasa'])>0 else 0) for t,e in lista)
        tf=min(1.0,(V_LANZ if f=='lanzamiento' else V_IMP)/max(0.1,fin))
        lista.sort(key=lambda te:-importancia(te[1]))
        conv=[]
        for t,e in lista:
            d=emisor(e,(t-base)*tf,tf,cx,cy)
            if d: conv.append(suavizar_oscuros(d))
            if len(conv)>=MAX_EMI[f]: break
        if conv:
            out[f]={'emisores':conv,'tf':tf,'base':base}
    # mallas fijas (piezas 3D quietas) y VFX Graph aproximado
    for fj in datos['fijas']:
        if not fj.get('malla') or not os.path.exists(SRC+'mallas/%s.obj'%fj['malla']): continue
        e={'malla':fj['malla'],'tex':fj.get('tex'),'aditivo':False}
        dst=out.setdefault('impacto',{'emisores':[],'tf':1.0,'base':imp or 0.0})
        dst['emisores'].append({'n':1,'vida':0.6,'retardo':0.0,'emision':0.0,'explosivo':1.0,'vel':[0,0],'tam':[2.5*max(fj['escala'][:2]),2.5*max(fj['escala'][:2])],
            'curva_tam':[[0,0.6],[0.2,1.0],[1,1.0]],'rampa':[[0,1,1,1,0],[0.15,1,1,1,1],[0.75,1,1,1,1],[1,1,1,1,0]],'aditivo':False,'radio':0,'off':[0,0],'grav':0,'rot':[0,0],'tex':sprite_malla(e)})
    for vg in datos['vfx']:
        for tx in vg.get('texs',[])[:2]:
            dst=out.setdefault('impacto',{'emisores':[],'tf':1.0,'base':imp or 0.0})
            dst['emisores'].append({'n':14,'vida':0.6,'retardo':0.0,'emision':0.15,'explosivo':0.6,'vel':[2,5],'tam':[0.6,1.6],'curva_tam':[[0,0.4],[0.3,1],[1,0.2]],
                'rampa':[[0,1,1,1,0.9],[0.6,1,1,1,0.7],[1,1,1,1,0]],'aditivo':True,'radio':0.4,'off':[0,0],'grav':0,'rot':[0,6.28],'tex':tx,'vfx_graph':True})
    if not out: continue
    # cámara: sacudidas y destellos de la línea de tiempo original, en su fase
    cam=[]
    for tipo,clave in [('sacudida','sacudidas'),('destello','destellos'),('sacudida','fov')]:
        for st,du in L[clave]:
            if imp is not None and st < imp-0.05 and 'lanzamiento' in out:
                cam.append({'fase':'lanzamiento','tipo':tipo,'t':round(st*out['lanzamiento']['tf'],3),'dur':round(min(0.5,du),3)})
            elif 'impacto' in out:
                b=out['impacto']['base']; cam.append({'fase':'impacto','tipo':tipo,'t':round(max(0,st-b)*out['impacto']['tf'],3),'dur':round(min(0.5,du),3)})
    ef={'camara':cam[:6]}
    for f,v in out.items():
        ef[f]={'emisores':v['emisores'],'duracion':round(max(x['retardo']+x['emision']+x['vida'] for x in v['emisores']),3)}
    efectos[nombre]=ef

# ---------------------------------------------------------------- pre-render de mallas con Godot
os.makedirs('/tmp/mallas_out',exist_ok=True)
json.dump(list(trabajos.values()),open('/tmp/trabajos.json','w'))
print('mallas a pre-renderizar',len(trabajos))
subprocess.run(['xvfb-run','-a','-s','-screen 0 640x480x24',GODOT,'--path','/home/claude/fxtools/render3d','--rendering-driver','opengl3','-s','render.gd','--','/tmp/trabajos.json','/tmp/mallas_out'],capture_output=True,timeout=900)
hechas={os.path.basename(f)[:-4] for f in os.listdir('/tmp/mallas_out')}
print('pre-renderizadas',len(hechas))

# ---------------------------------------------------------------- texturas finales
for f in os.listdir(DST): os.remove(DST+f)
usadas=set(); tiles=collections.defaultdict(lambda:1)
for ef in efectos.values():
    for f in ('lanzamiento','impacto'):
        for e in ef.get(f,{}).get('emisores',[]):
            usadas.add(e['tex']); tiles[e['tex']]=max(tiles[e['tex']],e.get('hf',1),e.get('vf',1))
# estela genérica: trazo vertical suave
g=np.zeros((64,8,4),np.uint8); g[...,:3]=255
for y in range(64): g[y,:,3]=(np.array([0.2,0.6,1,1,1,1,0.6,0.2])*255*min(1,(y/64)*1.5)).astype(np.uint8)
Image.fromarray(g,'RGBA').save(DST+'estela_generica.png')
solidas=set()
for t in usadas:
    if t=='estela_generica': continue
    src='/tmp/mallas_out/%s.png'%t if t.startswith('m_') else SRC+'tex/%s.png'%t
    if not os.path.exists(src): solidas.add(t); continue
    im=Image.open(src).convert('RGBA')
    obj=256 if tiles[t]<=1 else min(2048,max(256,64*tiles[t]))
    if max(im.size)>obj: im.thumbnail((obj,obj),Image.LANCZOS)
    a=np.array(im).astype(np.float32)
    if a[...,3].min()>=250:
        rgb=a[...,:3]; al=rgb.max(axis=2); out_=np.zeros_like(a)
        out_[...,:3]=np.clip(rgb/np.maximum(al,1)[...,None]*255,0,255); out_[...,3]=al; a=out_
    if a[...,3].mean()/255>0.75 and not t.startswith('m_'): solidas.add(t); continue
    Image.fromarray(a.astype(np.uint8),'RGBA').save(DST+'%s.png'%t.replace(' ','_'))
for k in list(efectos):
    ef=efectos[k]
    for f in ('lanzamiento','impacto'):
        if f not in ef: continue
        ef[f]['emisores']=[e for e in ef[f]['emisores'] if e['tex'] not in solidas]
        for e in ef[f]['emisores']: e['tex']=e['tex'].replace(' ','_')
        if not ef[f]['emisores']: del ef[f]; continue
        ef[f]['duracion']=round(max(x['retardo']+x['emision']+x['vida'] for x in ef[f]['emisores']),3)
    if 'impacto' not in ef and 'lanzamiento' not in ef: del efectos[k]
mapa={}
for g_,v in sk.items():
    nm=v['anim'].rsplit('/',1)[1][:-7]
    if nm in efectos: mapa[g_]=nm
cnt=collections.defaultdict(collections.Counter)
for g_,n in mapa.items(): cnt[sk[g_]['tipo']][n]+=1
def peso(n): return sum(len(efectos[n].get(f,{}).get('emisores',[])) for f in ('lanzamiento','impacto'))
por_tipo={str(t):sorted(c,key=lambda n:(peso(n),efectos[n].get('impacto',{}).get('duracion',9)))[0] for t,c in cnt.items()}
json.dump({'skills':mapa,'efectos':efectos,'por_tipo':por_tipo},open(G+'data/skill_fx.json','w'),ensure_ascii=False)
st=collections.Counter()
for ef in efectos.values():
    st['con_lanzamiento']+= 'lanzamiento' in ef; st['camara']+=len(ef['camara'])
    for f in ('lanzamiento','impacto'):
        for e in ef.get(f,{}).get('emisores',[]):
            st['emisores']+=1; st['mallas']+=e['tex'].startswith('m_'); st['estelas']+='estela' in e; st['vfx_graph']+=bool(e.get('vfx_graph'))
print('efectos',len(efectos),'skills',len(mapa),dict(st),'solidas',solidas)
