# 1.1: Animon de historia de la región (capítulo Magnolia). Generaliza jefes_historia.py (0.20) a una lista de especies.
# Uso: python3 tools/personajes/animon_historia.py venomera volcabeko ...   (sin argumentos: los de Magnolia)
# Sprites: hojas Walk_Front/Back/Left/Right de team17_animon_textures_assets_<id>.bundle -> assets/animon/<id>.png
# Datos: FormData (Type1/2, StatMinValues, CatchRate, Weaknesses, SkillPool) -> data/animon.json con "solo_historia": true
# (no salen en las hordas; sí en la Animonpedia y en sus combates de historia). Si una especie ya existe se deja como está.
import json, collections, os, sys
import UnityPy
from PIL import Image
G = '/home/claude/animonsurvivor/'
B = '/home/claude/game/LumenTale Memories of Trey/LumenTale Memories of Trey_Data/StreamingAssets/aa/StandaloneWindows64/'
DB = '/home/claude/extract/db/'
L = json.load(open('/home/claude/extract/loc/es.json'))
F = json.load(open(DB + 'FormData.json'))
S = {s['_pid']: s for s in json.load(open(DB + 'SkillData.json'))}
AD = {a['m_Name'].lower(): a for a in json.load(open(DB + 'AnimonData.json'))}
A = json.load(open(G + 'data/animon.json'))
LIB = {}
for a in A['animon']:
    for s in a['skills']:
        LIB.setdefault(s['id'], s)
DIRS = ['Front', 'Back', 'Left', 'Right']   # filas: down, up, left, right
MAGNOLIA = ('venomera volcabeko armansient konbian dracumar skeletape babalure inkrow natmiss nanafin zenicore luxecko nefandle silverus phumowl '
            'rainagon owaxle foiequack klawller therapix anizord papaco birchette scaraburst chromaura twinkler pinchop eterjian majetsune').split()
explicitos = bool(sys.argv[1:])
ids = sys.argv[1:] or MAGNOLIA
existentes = {a['id'] for a in A['animon']} if not explicitos else set()   # con ids explícitos se rehacen

def hojas(id_):
    env = UnityPy.load(B + 'team17_animon_textures_assets_%s.bundle' % id_)
    tex, spr = {}, collections.defaultdict(list)
    for o in env.objects:
        if o.type.name == 'Texture2D':
            t = o.read(); tex[t.m_Name] = t.image
        elif o.type.name == 'Sprite':
            s = o.read(); spr[s.m_Name.rsplit('_', 1)[0]].append(s)
    return tex, spr

def icono(id_, cap, tex):
    if 'Icon_%s' % cap in tex:
        return tex['Icon_%s' % cap]
    cand = sorted(k for k in tex if k.startswith('Icon_') and 'ost' not in k)
    if cand:
        return tex[cand[0]]
    p = B + 'team17_general_textures_assets_icon_%s.bundle' % id_
    if os.path.exists(p):
        for o in UnityPy.load(p).objects:
            if o.type.name == 'Texture2D':
                return o.read().image
    p = '/home/claude/extract/icons/Icon_%s.png' % cap
    return Image.open(p) if os.path.exists(p) else None

fallos = []
for id_ in ids:
    if id_ in existentes:
        print(id_, 'ya existe'); continue
    try:
        pid = AD[id_]['_pid']
        tex, spr = hojas(id_)
        cap = id_.capitalize()
        filas = []
        estatico = ('%s_Walk_Front' % cap) not in tex
        if not estatico:
            for d in DIRS:
                k = '%s_Walk_%s' % (cap, d)
                im = tex[k]
                fr = sorted(spr[k], key=lambda s: int(s.m_Name.rsplit('_', 1)[1]))
                cel = []
                for s in fr:
                    r = s.m_Rect
                    cel.append(im.crop((int(r.x), im.height - int(r.y + r.height), int(r.x + r.width), im.height - int(r.y))))
                filas.append(cel)
        else:
            # Especies que en el original solo existen en combate (sin hoja de caminar): se usa su arte de combate
            # (frente y espalda) sin inventar animaciones; el juego solo lo desplaza.
            def arte(sufijo):
                c = [k for k in tex if k.endswith('_' + sufijo) and not k.startswith('Icon') and 'ost' not in k]
                return tex[sorted(c)[0]] if c else None
            sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
            import rig2d
            try:
                fr_, es_ = rig2d.ensamblar(id_, 'Front'), rig2d.ensamblar(id_, 'Back')   # piezas originales en reposo (rig 2D)
            except Exception:
                fr_ = es_ = None
            if fr_ is None:
                fr_, es_ = arte('Front'), arte('Back')
            if es_ is None:
                es_ = fr_
            filas = [[fr_.convert('RGBA')] * 6, [es_.convert('RGBA')] * 6, [fr_.convert('RGBA')] * 6, [fr_.transpose(Image.FLIP_LEFT_RIGHT).convert('RGBA')] * 6]
        caja = None
        for f_ in filas:
            for c in f_:
                b = c.getbbox()
                if b:
                    caja = b if caja is None else (min(caja[0], b[0]), min(caja[1], b[1]), max(caja[2], b[2]), max(caja[3], b[3]))
        filas = [[c.crop((caja[0], caja[1], min(caja[2], c.width), min(caja[3], c.height))) for c in f_] for f_ in filas]
        w = max(c.width for f in filas for c in f); h = max(c.height for f in filas for c in f)
        n = max(len(f) for f in filas)
        hoja = Image.new('RGBA', (w * n, h * 4))
        for r, f in enumerate(filas):
            for c, im in enumerate(f):
                hoja.paste(im, (c * w + (w - im.width) // 2, r * h + (h - im.height)))
        k = 110.0 / h
        hoja = hoja.resize((max(n, int(hoja.width * k)), int(hoja.height * k)), Image.LANCZOS)
        w2, h2 = hoja.width // n, hoja.height // 4
        hoja.save(G + 'assets/animon/%s.png' % id_)
        ic = icono(id_, cap, tex)
        if ic is not None:
            ic = ic.copy(); ic.thumbnail((103, 208)); ic.save(G + 'assets/icons/%s.png' % id_)
        f = [x for x in F if x['ParentData']['m_PathID'] == pid][0]
        skills = []
        for e in f['SkillPool']['Skills']:
            sk = S.get(e['Skill']['m_PathID'])
            lm = [m for m in e['LearnMethods'] if m['Method'] == 0]
            if sk and lm and sk['_guid'] in LIB:
                s = dict(LIB[sk['_guid']]); s['nivel'] = int(lm[0]['Level']); skills.append(s)
        # si el original trae pocas skills conocidas por el juego, se completan con las del mismo tipo (daño) y Placaje
        if len(skills) < 3:
            tipos_ = {f['Type1'], f['Type2']}
            extra = sorted((v for v in LIB.values() if v.get('tipo') in tipos_ and v.get('categoria') in (0, 1) and v.get('poder', 0) > 0), key=lambda v: v.get('poder', 0))
            if not any(x['nombre'] == 'Placaje' for x in skills):
                pl = [v for v in LIB.values() if v.get('nombre') == 'Placaje']
                extra = pl[:1] + extra
            for v in extra:
                if len(skills) >= 4:
                    break
                if all(x['id'] != v['id'] for x in skills):
                    t = dict(v); t['nivel'] = 1 + 6 * len(skills); skills.append(t)
        nombre = L['ANIMON_NAMES'].get('ANIMON_NAME_%s' % id_.upper(), cap)
        desc = next((v for k2, v in L['ANIMON_DESCRIPTION'].items() if id_ in k2.lower()), '')
        ent = {'id': id_, 'nombre': nombre if nombre else cap, 'guid': '', 'tipos': [f['Type1'], f['Type2']] if f['Type2'] != f['Type1'] else [f['Type1']],
               'debilidades': f['Weaknesses'], 'stats': f['StatMinValues'], 'captura': f['CatchRate'], 'desc': desc,
               'sprite': {'archivo': 'res://assets/animon/%s.png' % id_, 'w': w2, 'h': h2, 'frames': n, 'ax': w2 // 2, 'ay': h2 - 4},
               'icono': 'res://assets/icons/%s.png' % id_, 'skills': skills, 'linea': id_, 'evoluciona': [], 'carta': '', 'memo': [], 'formas': [],
               'botin': [], 'forma_base': '', 'solo_historia': True}
        A['animon'] = [a for a in A['animon'] if a['id'] != id_] + [ent]
        print(id_, ent['nombre'], ent['tipos'], ent['stats'], len(skills), 'skills', (w2, h2), n, 'fotogramas', 'icono' if ic is not None else 'SIN icono')
    except Exception as e:
        fallos.append((id_, repr(e)[:100])); print('FALLA', id_, repr(e)[:100])
json.dump(A, open(G + 'data/animon.json', 'w'), ensure_ascii=False, indent=1)
print('fallos:', fallos)
