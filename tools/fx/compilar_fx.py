# Compila las animaciones originales de skills (skillfx.json) a emisores 2D para Godot (data/skill_fx.json)
import json, os, shutil, statistics
SRC='/home/claude/extract/skillfx/'; G='/home/claude/animonsurvivor/'
fx=json.load(open(SRC+'skillfx.json')); sk=json.load(open('/home/claude/extract/skill_anim.json'))
os.makedirs(G+'assets/fx/skills',exist_ok=True)
VENTANA=1.4   # segundos máximos del efecto en el survivor
MAX_EMI=10; MAX_PART=28
def mm(c,k='max'): return float(c) if isinstance(c,(int,float)) else (float(c.get(k,0)) if c else 0.0)
def rampa(e):
    base=e['color'].get('color') or [1,1,1,1]
    if 'grad' in e['color']:
        g=e['color']['grad']; base=g['c'][0][1]+[g['a'][0][1]]
    tint=e.get('tinte') or [1,1,1,1]
    # aditivo con tinte HDR: normalizar
    mx=max(tint[:3]) if max(tint[:3])>1 else 1
    tint=[tint[0]/mx,tint[1]/mx,tint[2]/mx,min(1,tint[3])]
    c0=[base[i]*tint[i] for i in range(4)]
    pts=[]
    cv=e.get('col_vida')
    if cv and 'grad' in cv:
        g=cv['grad']; ts=sorted(set([t for t,_ in g['c']]+[t for t,_ in g['a']]))
        def interp(keys,t):
            keys=sorted(keys,key=lambda k:k[0])
            if t<=keys[0][0]: return keys[0][1]
            for (t0,v0),(t1,v1) in zip(keys,keys[1:]):
                if t<=t1:
                    f=(t-t0)/max(1e-6,t1-t0)
                    return [a+(b-a)*f for a,b in zip(v0,v1)] if isinstance(v0,list) else v0+(v1-v0)*f
            return keys[-1][1]
        for t in ts:
            cc=interp(g['c'],t); a=interp(g['a'],t)
            pts.append([round(t,3)]+[round(c0[i]*cc[i],3) for i in range(3)]+[round(c0[3]*a,3)])
    else:
        pts=[[0]+[round(x,3) for x in c0],[0.7]+[round(x,3) for x in c0],[1]+[round(x,3) for x in c0[:3]]+[0.0]]
    return pts
efectos={}; texusadas=set()
for path,emis in fx.items():
    nombre=path.rsplit('/',1)[1][:-7]
    ok=[e for e in emis if e.get('tex') and e.get('modo_render',0)!=5 and not e.get('sin_material')]
    if not ok: continue
    # tiempo total original
    fin=max(mm(e['retardo'])+mm(e['vida'])+(mm(e['duracion']) if mm(e['tasa'])>0 else 0) for e in ok)
    tf=min(1.0,VENTANA/max(0.1,fin))
    pos=[e['pos'] for e in ok]
    cx=statistics.median(p[0] for p in pos); cy=statistics.median(p[1] for p in pos)
    # importancia: tamaño*partículas
    def n_part(e):
        n=sum(b['n']*max(1,b['ciclos']) for b in e['rafagas'])
        if mm(e['tasa'])>0: n+=mm(e['tasa'])*min(mm(e['duracion']),2.0)*(0.6 if e['tasa'].get('curva') else 1)
        return max(1,min(MAX_PART,int(round(n))))
    ok.sort(key=lambda e:-(mm(e['tam'])*n_part(e)**0.5))
    lista=[]
    for e in ok[:MAX_EMI]:
        n=n_part(e)
        vida=max(0.08,mm(e['vida'])*tf); ret=mm(e['retardo'])*tf
        rafaga=sum(b['n'] for b in e['rafagas'])>0 and mm(e['tasa'])==0
        dur_emision=(max(b['t']+b['intervalo']*max(0,b['ciclos']-1) for b in e['rafagas']) if rafaga else min(mm(e['duracion']),2.0))*tf
        tc=e.get('tam_vida'); curva=tc.get('curva') if tc else None
        uv=e.get('uv')
        d={'tex':e['tex'],'n':n,'vida':round(vida,3),'retardo':round(ret,3),'emision':round(dur_emision,3),
           'explosivo':1.0 if rafaga and dur_emision<0.05 else 0.0,
           'vel':[round(mm(e['vel'],'min')*tf**-0.5,3),round(mm(e['vel'])*tf**-0.5,3)],
           'tam':[round(mm(e['tam'],'min'),3),round(mm(e['tam']),3)],
           'curva_tam':[[round(a,3),round(b,3)] for a,b in curva] if curva else None,
           'rampa':rampa(e),'aditivo':bool(e['aditivo']),
           'radio':round(min(3.0,e['forma']['radio']*max(e['forma']['escala'])) if e['forma']['activa'] else 0.0,3),
           'off':[round(max(-2.5,min(2.5,e['pos'][0]-cx)),3),round(max(-2.5,min(2.5,-(e['pos'][1]-cy))),3)],
           'grav':round(mm(e['gravedad'])*9.8,3),
           'rot':[round(mm(e['rot'],'min'),3),round(mm(e['rot']),3)],
           'malla':e.get('modo_render',0)==4, 'estirado':e.get('modo_render',0)==1}
        if 'HCFX' in e['tex'] and not uv:
            continue   # atlas HCFX sin hoja: la región la elige el shader original
        if uv:
            d['hf']=uv['x']; d['vf']=uv['y']
            fr=uv['frame']; anim = 'curva' in fr
            d['anim']=float(uv.get('ciclos',1)) if anim else 0.0
            d['frame0']=[mm(fr,'min'),mm(fr)]
            # atlas HCFX: los sprites ocupan celdas de una rejilla 8x8 (las mallas originales abarcan varias celdas)
            if 'HCFX' in e['tex'] and uv['x']>8 and uv['x']==uv['y']:
                f=uv['x']//8
                def a8(v):
                    idx=min(uv['x']*uv['y']-1,int(v*uv['x']*uv['y'])); cx=idx%uv['x']; cy=idx//uv['x']
                    return round(((cy//f)*8+cx//f+0.5)/64.0,4)
                d['frame0']=[a8(d['frame0'][0]),a8(d['frame0'][1])]; d['hf']=8; d['vf']=8
                if anim: d['anim']=0.0
        lista.append(d); texusadas.add(e['tex'])
    efectos[nombre]={'emisores':lista,'duracion':round(max(x['retardo']+x['emision']+x['vida'] for x in lista),3)}
mapa={}
for g,v in sk.items():
    nm=v['anim'].rsplit('/',1)[1][:-7]
    if nm in efectos: mapa[g]=nm
from PIL import Image
import numpy as np, glob, collections
for f in glob.glob(G+'assets/fx/skills/*.png'): os.remove(f)
tiles=collections.defaultdict(lambda:1)
for ef in efectos.values():
    for e in ef['emisores']: tiles[e['tex']]=max(tiles[e['tex']],e.get('hf',1),e.get('vf',1))
solidas=set()
for t in texusadas:
    im=Image.open(SRC+'tex/%s.png'%t).convert('RGBA')
    obj=256 if tiles[t]<=1 else min(2048,max(256,64*tiles[t]))
    if max(im.size)>obj: im.thumbnail((obj,obj),Image.LANCZOS)
    a=np.array(im).astype(np.float32)
    if a[...,3].min()>=250:
        rgb=a[...,:3]; al=rgb.max(axis=2); out=np.zeros_like(a)
        out[...,:3]=np.clip(rgb/np.maximum(al,1)[...,None]*255,0,255); out[...,3]=al
        a=out
    if a[...,3].mean()/255>0.75: solidas.add(t); continue
    Image.fromarray(a.astype(np.uint8),'RGBA').save(G+'assets/fx/skills/%s.png'%t.replace(' ','_'))
for k in list(efectos):
    efectos[k]['emisores']=[e for e in efectos[k]['emisores'] if e['tex'] not in solidas]
    for e in efectos[k]['emisores']: e['tex']=e['tex'].replace(' ','_')
    if not efectos[k]['emisores']: del efectos[k]; continue
    efectos[k]['duracion']=round(max(x['retardo']+x['emision']+x['vida'] for x in efectos[k]['emisores']),3)
mapa={g:n for g,n in mapa.items() if n in efectos}
cnt=collections.defaultdict(collections.Counter)
for g,n in mapa.items(): cnt[sk[g]['tipo']][n]+=1
por_tipo={str(t):sorted(c,key=lambda n:(len(efectos[n]['emisores']),efectos[n]['duracion']))[0] for t,c in cnt.items()}
json.dump({'skills':mapa,'efectos':efectos,'por_tipo':por_tipo},open(G+'data/skill_fx.json','w'),ensure_ascii=False)
print('solidas',solidas)
print('efectos',len(efectos),'skills',len(mapa),'texturas',len(texusadas),'emisores',sum(len(e['emisores']) for e in efectos.values()))
