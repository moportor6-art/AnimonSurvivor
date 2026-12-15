# Extrae sprites de personajes del overworld original y arma una hoja por personaje:
# filas: andar abajo, arriba, izquierda, derecha, reposo abajo, arriba, izquierda, derecha (+ poder abajo, arriba, izq, der si lo tiene)
# Uso: python3 personajes.py <salida> [ids,separados,por,comas]
import sys, os, json, collections
exec(open('/home/claude/bake/explore.py').read().split('if __name__')[0])
import UnityPy
from PIL import Image
B='Assets/Sprites/Overworld/Character/'
P={
 'ales':  {'walk':['Ales/Ales_walk_front','Ales/Ales_walk_back','Ales/ales_walk_left','Ales/Ales_walk_right'],'idle':['Ales/Ales_Idle','Ales/ALES_NOHOOD_IDLE_BACK',None,None]},
 'julia': {'walk':['Julia/SP_Julia_Walk_front','Julia/SP_Julia_Walk_back','Julia/SP_Julia_Walk_left','Julia/SP_Julia_Walk_right'],'idle':['Julia/SP_Julia_Idle_front','Julia/SP_Julia_Idle_back','Julia/SP_Julia_Idle_left','Julia/SP_Julia_Idle_right']},
 'max':   {'walk':['Max/max-walk-front','Max/max-walk-back','Max/max-walk-left','Max/max-walk-right'],'idle':['Max/max-idle-front','Max/max-idle-back','Max/max-idle-left','Max/max-idle-right']},
 'niki':  {'walk':['Niki/SP_Niki_Walk_front','Niki/SP_Niki_Walk_back','Niki/SP_Niki_Walk_left','Niki/SP_Niki_Walk_right'],'idle':['Niki/SP_Niki_Idle_front','Niki/SP_Niki_Idle_back','Niki/SP_Niki_Idle_left','Niki/SP_Niki_Idle_right']},
 'kapan': {'walk':['Kapan/Kapan_walk_front','Kapan/Kapan_walk_back','Kapan/Kapan_walk_left','Kapan/Kapan_walk_right'],'idle':['Kapan/KAPAN_IDLE_FRONT','Kapan/KAPAN_IDLE_BACK','Kapan/KAPAN_IDLE_LEFT','Kapan/KAPAN_IDLE_RIGHT']},
 'blanco':{'walk':['Blanco/BLANCO_WALK_FRONT','Blanco/BLANCO_WALK_BACK','Blanco/BLANCO_WALK_LEFT','Blanco/BLANCO_WALK_RIGHT'],'idle':['Blanco/BLANCO_IDLE_front','Blanco/BLANCO_IDLE_back','Blanco/BLANCO_IDLE_left','Blanco/BLANCO_IDLE_right']},
 'nada':  {'walk':['Nada/NADA_WALK_FRONT','Nada/NADA_WALK_BACK','Nada/NADA_WALK_LEFT','Nada/NADA_WALK_RIGHT'],'idle':['Nada/NADA_IDLE_front','Nada/NADA_IDLE_back','Nada/NADA_IDLE_left','Nada/NADA_IDLE_right'],
          'poder':['Nada/Nada_Powers_Front','Nada/Nada_Powers_Back','Nada/Nada_Powers_SideL','Nada/Nada_Powers_SideR']},  # 0.20+/1.0
 'bash':  {'walk':['Voltar/Bash/SP_Bash_Walk_front','Voltar/Bash/SP_Bash_Walk_back','Voltar/Bash/SP_Bash_Walk_left','Voltar/Bash/SP_Bash_Walk_right'],'idle':['Voltar/Bash/SP_Bash_Idle_front','Voltar/Bash/SP_Bash_Idle_back','Voltar/Bash/SP_Bash_Idle_left','Voltar/Bash/SP_Bash_Idle_right']},
}
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
low={k.lower():k for k in keys if isinstance(k,str) and k.startswith(B)}
def bundle_de(path):
    for e in entries:
        if keys[e[5]]==path:
            return [AA+"StandaloneWindows64/"+ids[entries[x][0]].split('\\')[-1] for x in m.get(e[2],[])][:1]
cache={}
def frames(rel):
    if rel is None: return None
    path=low.get((B+rel+'.png').lower())
    if not path: print('falta',rel); return None
    bl=bundle_de(path)
    if bl[0] not in cache: cache[bl[0]]=UnityPy.load(*bl)
    env=cache[bl[0]]
    nombre=path.split('/')[-1][:-4]
    tex=None; sps=[]
    for o in env.objects:
        if o.type.name=='Texture2D' and o.peek_name()==nombre: tex=o.read()
    for o in env.objects:
        if o.type.name=='Sprite':
            n=o.peek_name()
            if n==nombre or (n.startswith(nombre+'_') and n[len(nombre)+1:].isdigit()):
                s=o.read(); sps.append((int(n[len(nombre)+1:]) if n!=nombre else 0, s))
    if tex is None: print('sin textura',rel); return None
    im=tex.image; H=im.height
    sps.sort(key=lambda x:x[0])
    res=[]
    if not sps: return [(im,(0.5,0.0))]
    for _,s in sps:
        r=s.m_Rect; x,y,w,h=r.x,r.y,r.width,r.height
        c=im.crop((int(x),int(H-y-h),int(x+w),int(H-y)))
        pv=s.m_Pivot if hasattr(s,'m_Pivot') else None
        res.append((c,(pv.x,pv.y) if pv else (0.5,0.0)))
    return res
SOLO=sys.argv[2].split(',') if len(sys.argv)>2 else list(P)
for pid,d in P.items():
    if pid not in SOLO: continue
    filas=[frames(r) for r in d['walk']]+[frames(r) for r in d['idle']]+([frames(r) for r in d['poder']] if 'poder' in d else [])
    # faltantes: reposo = primer frame de andar; izquierda/derecha = espejo
    for i in range(4):
        if filas[4+i] is None and filas[i]: filas[4+i]=[filas[i][0]]
    for a,b in ((2,3),(3,2),(6,7),(7,6)):
        if filas[a] is None and filas[b]: filas[a]=[(f.transpose(Image.FLIP_LEFT_RIGHT),(1-p[0],p[1])) for f,p in filas[b]]
    cw=max(f.width for fl in filas if fl for f,_ in fl); ch=max(f.height for fl in filas if fl for f,_ in fl)
    nc=max(len(fl) for fl in filas if fl)
    sheet=Image.new('RGBA',(cw*nc,ch*len(filas)),(0,0,0,0))
    cuenta=[]
    for r,fl in enumerate(filas):
        cuenta.append(len(fl) if fl else 0)
        for c,(f,pv) in enumerate(fl or []):
            # alinear por el pivote (pies) al centro inferior de la celda
            px=int(cw/2-pv[0]*f.width); py=int(ch-(1-pv[1])*f.height) if False else ch-f.height
            sheet.paste(f,(c*cw+px,r*ch+py))
    sheet.save(f'{OUT}/{pid}.png')
    json.dump({'celda':[cw,ch],'columnas':nc,'frames':cuenta},open(f'{OUT}/{pid}.json','w'))
    print(pid,cw,ch,nc,cuenta)
