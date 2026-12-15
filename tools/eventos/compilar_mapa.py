# 0.19: eventos en el mapa -> data/eventos_mapa.json + assets/eventos/
# Entrada (extraído del cliente con UnityPy + TypeTreeGenerator, ver tools/eventos/LEEME.md):
#   /home/claude/extract/acciones.json  (ShopAction, DisplayNewspaperArticleAction… de los grafos de eventos)
#   /home/claude/extract/db/ItemData.json, CampData.json
#   /home/claude/extract/loc/es.json    (tablas de textos en español)
#   /home/claude/props/*.png            (candado y teletransporte pre-renderizados con tools/fx/render3d)
import json, os, re, shutil, glob, collections
import UnityPy
G = '/home/claude/animonsurvivor/'
X = '/home/claude/extract/'
B = '/home/claude/lumentale/LumenTale Memories of Trey_Data/StreamingAssets/aa/StandaloneWindows64/'
A = json.load(open(X + 'acciones.json'))
I = {i['_guid']: i for i in json.load(open(X + 'db/ItemData.json'))}
O = {o['id']: o for o in json.load(open(G + 'data/objetos.json'))['objetos']}
L = json.load(open(X + 'loc/es.json'))
def nid(n): return n.lower().replace(' ', '_')

# tiendas: objetos de las ShopAction de cada región (los que existen en el survivor), con su precio original
REG = {'magnolia': 'magnolia', 'borgoiride': 'borgoiride', 'costalinda': 'costalinda', 'mirasilva': 'mirasilva', 'altipetra': 'altipetra',
       'arsilia': 'arsilia', 'memorenia': 'memorenia', 'volteria': 'voltar', 'paradine': 'paradine', 'speranova': 'speranova', '': 'general', 'areasandinter': 'general'}
tiendas = collections.defaultdict(dict)
for s in A['ShopAction']:
    b = s['_bundle'].replace('events_assets_', '').replace('.bundle', '')
    r = REG.get(b, 'general')
    for e in s['Data']['Entries']:
        it = I.get(e['GUID']['GUID'])
        if not it:
            continue
        k = nid(it['m_Name'])
        # en el survivor solo sirve lo que se usa en partida (los ingredientes y materiales solo se venden)
        if k in O and O[k].get('categoria') in ('consumible', 'bilia', 'comida', 'entrenamiento', 'equipable', 'pirita', 'memo'):
            precio = int(e.get('PriceOverride') or e.get('Price') or 0) or int(it.get('Price') or 0) or int(O[k].get('precio', 0))
            if precio > 0:
                tiendas[r][k] = precio
tiendas = {r: [{'id': k, 'precio': v} for k, v in sorted(d.items(), key=lambda x: x[1])] for r, d in tiendas.items()}

# beneficios de los campamentos (CampData) y su texto original
EF = {'ExpBoostCampEffect': 'xp', 'DamageBoostCampEffect': 'dano', 'LostCampEffect': 'perdidos', 'CatchrateBoostCampEffect': 'captura',
      'DropBoostCampEffect': 'botin', 'MoneyBoostCampEffect': 'dinero'}
camps = {}
for c in json.load(open(X + 'db/CampData.json')):
    r = c['references']['RefIds'][0]
    d = r['data']
    inc = float(d['Increment'])
    pct = round((inc - 1.0) * 100) if r['type']['class'] == 'DamageBoostCampEffect' else round(inc * 100)
    camps[c['m_Name'].replace('_CampData', '').replace('_CenterCampData', '')] = {
        'efecto': EF[r['type']['class']], 'pct': pct, 'seg': int(d['Duration']),
        'texto': L['UI'][d['Description']].replace('{0}', str(pct))}

# periódico: titulares originales de «La gaceta Lumen» y sus fotos
D = L['DIALOGUE']
tit = [v for k, v in D.items() if '[Newspaper]' in k]
cabecera = next((t for t in tit if 'gaceta' in t.lower()), 'La gaceta Lumen')
aviso = next((t for t in tit if 'nueva edición' in t.lower()), '')
titulares = [t for t in tit if t not in (cabecera, aviso)]
os.makedirs(G + 'assets/eventos', exist_ok=True)
fotos = []
for f in sorted(glob.glob(B + 'team17_general_textures_assets_newspaper_*.bundle')):
    for o in UnityPy.load(f).objects:
        if o.type.name == 'Texture2D':
            t = o.read()
            if t.m_Width < 900 or t.m_Name.startswith('Holoken'):
                continue
            n = 'periodico_' + re.sub(r'[^a-z0-9]+', '_', t.m_Name.lower()).strip('_')
            im = t.image.convert('RGB')
            im.thumbnail((768, 432))
            im.save(G + 'assets/eventos/%s.jpg' % n, quality=86)
            fotos.append('res://assets/eventos/%s.jpg' % n)
for n in ('candado', 'teleport'):
    shutil.copy('/home/claude/props/%s.png' % n, G + 'assets/eventos/%s.png' % n)

textos = {k: L['UI'][k] for k in ('SHOP_LABEL', 'SHOP_THANKS_TEXT', 'SHOP_PLEASURE_TEXT', 'TELEPORT_BUTTON_PROMPT')}
textos['SHOP_BONUS_MESSAGE'] = L['SYSTEM']['SHOP_BONUS_MESSAGE']
textos['flauta_nombre'] = L['ITEM_NAME'].get('ITEM_NAME_FLAUTO_ARCANO', O.get('flauto_arcano', {}).get('nombre', 'Flauta'))
out = {'tiendas': tiendas, 'campamentos': camps, 'periodico': {'cabecera': cabecera, 'aviso': aviso, 'titulares': titulares, 'fotos': fotos}, 'textos': textos}
json.dump(out, open(G + 'data/eventos_mapa.json', 'w'), ensure_ascii=False, indent=1)
print({r: len(v) for r, v in tiendas.items()}, camps, len(titulares), len(fotos), textos)
