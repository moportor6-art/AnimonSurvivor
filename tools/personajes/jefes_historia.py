# 0.20: Iotamor y Pymant (jefes del capítulo 1) con sus sprites, tipos, características y skills originales.
# Sprites: hojas Walk_Front/Back/Left/Right de team17_animon_textures_assets_<id>.bundle (6 fotogramas) -> assets/animon/<id>.png
# Datos: FormData (Type1/2, StatMinValues, CatchRate, Weaknesses, SkillPool) -> data/animon.json con "solo_historia": true
# (no salen en las hordas; sí en la Animonpedia y en sus combates de historia).
import json, collections
import UnityPy
from PIL import Image
G = '/home/claude/animonsurvivor/'
B = '/home/claude/lumentale/LumenTale Memories of Trey_Data/StreamingAssets/aa/StandaloneWindows64/'
DB = '/home/claude/extract/db/'
L = json.load(open('/home/claude/extract/loc/es.json'))
F = json.load(open(DB + 'FormData.json'))
S = {s['_pid']: s for s in json.load(open(DB + 'SkillData.json'))}
A = json.load(open(G + 'data/animon.json'))
LIB = {}
for a in A['animon']:
    for s in a['skills']:
        LIB.setdefault(s['id'], s)
DIRS = ['Front', 'Back', 'Left', 'Right']   # filas: down, up, left, right
JEFES = {'iotamor': 6972546748790812234, 'pymant': 6324732084628237898}

def hojas(id_):
    env = UnityPy.load(B + 'team17_animon_textures_assets_%s.bundle' % id_)
    tex, spr = {}, collections.defaultdict(list)
    for o in env.objects:
        if o.type.name == 'Texture2D':
            t = o.read(); tex[t.m_Name] = t.image
        elif o.type.name == 'Sprite':
            s = o.read(); spr[s.m_Name.rsplit('_', 1)[0]].append(s)
    return tex, spr

for id_, pid in JEFES.items():
    tex, spr = hojas(id_)
    cap = id_.capitalize()
    filas = []
    for d in DIRS:
        k = '%s_Walk_%s' % (cap, d)
        im = tex[k]
        fr = sorted(spr[k], key=lambda s: int(s.m_Name.rsplit('_', 1)[1]))
        cel = []
        for s in fr:
            r = s.m_Rect
            # Unity mide la y desde abajo
            cel.append(im.crop((int(r.x), im.height - int(r.y + r.height), int(r.x + r.width), im.height - int(r.y))))
        filas.append(cel)
    # recorta el margen vacío común a todos los fotogramas (las hojas de Pymant traen mucho)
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
    # escala parecida a la de los demás jefes del survivor (alto ~ 110 px)
    k = 110.0 / h
    hoja = hoja.resize((int(hoja.width * k), int(hoja.height * k)), Image.LANCZOS)
    w2, h2 = hoja.width // n, hoja.height // 4
    hoja.save(G + 'assets/animon/%s.png' % id_)
    if 'Icon_%s' % cap not in tex:  # el icono de Pymant va en su propio bundle
        for o in UnityPy.load(B + 'team17_general_textures_assets_icon_%s.bundle' % id_).objects:
            if o.type.name == 'Texture2D':
                tex['Icon_%s' % cap] = o.read().image
    ic = tex['Icon_%s' % cap].copy(); ic.thumbnail((103, 208)); ic.save(G + 'assets/icons/%s.png' % id_)
    f = [x for x in F if x['ParentData']['m_PathID'] == pid][0]
    skills = []
    for e in f['SkillPool']['Skills']:
        sk = S.get(e['Skill']['m_PathID'])
        lm = [m for m in e['LearnMethods'] if m['Method'] == 0]
        if sk and lm and sk['_guid'] in LIB:
            s = dict(LIB[sk['_guid']]); s['nivel'] = int(lm[0]['Level']); skills.append(s)
    nombre = L['ANIMON_NAMES'].get('ANIMON_NAME_%s' % id_.upper(), cap)
    desc = next((v for k2, v in L['ANIMON_DESCRIPTION'].items() if id_ in k2.lower()), '')
    ent = {'id': id_, 'nombre': nombre if nombre else cap, 'guid': '', 'tipos': [f['Type1'], f['Type2']] if f['Type2'] != f['Type1'] else [f['Type1']],
           'debilidades': f['Weaknesses'], 'stats': f['StatMinValues'], 'captura': f['CatchRate'], 'desc': desc,
           'sprite': {'archivo': 'res://assets/animon/%s.png' % id_, 'w': w2, 'h': h2, 'frames': n, 'ax': w2 // 2, 'ay': h2 - 4},
           'icono': 'res://assets/icons/%s.png' % id_, 'skills': skills, 'linea': id_, 'evoluciona': [], 'carta': '', 'memo': [], 'formas': [],
           'botin': [], 'forma_base': '', 'solo_historia': True}
    A['animon'] = [a for a in A['animon'] if a['id'] != id_] + [ent]
    print(id_, ent['nombre'], ent['tipos'], ent['stats'], len(skills), 'skills', hoja.size, (w2, h2))
json.dump(A, open(G + 'data/animon.json', 'w'), ensure_ascii=False, indent=1)
