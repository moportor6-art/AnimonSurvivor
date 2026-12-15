# 0.15: Lumen rivales y campamentos de escuadrón (LumenData, SquadronData, LUMENSPEECH) -> data/lumen.json + assets/lumen
import json, os, re, shutil
from PIL import Image
G = '/home/claude/animonsurvivor/'; DB = '/home/claude/extract/db/'
G2P = json.load(open('/home/claude/extract/guid2path.json'))
L = json.load(open(DB + 'LumenData.json')); S = json.load(open(DB + 'SquadronData.json'))
A = {a['_pid']: a['m_Name'] for a in json.load(open(DB + 'AnimonData.json'))}
P = {l['_pid']: l for l in L}
NUESTRAS = {a['id'] for a in json.load(open(G + 'data/animon.json'))['animon']}
SP = json.load(open('/home/claude/extract/loc/es.json'))['LUMENSPEECH']
SETS = {f[:-5] for f in os.listdir('/home/claude/extract/lumen') if f.endswith('.json')}
for s in SETS:
    for ext in ('.png', '.json'): shutil.copy('/home/claude/extract/lumen/' + s + ext, G + 'assets/lumen/' + s + ext)
def sprite(l):
    p = G2P.get((l.get('LumenAnimatorReference') or {}).get('m_AssetGUID'), '').split('/')[-1]
    m = re.match(r'([A-Za-z]+)Lumen_?(\d)', p)
    if m:
        k = '%slumen_%s' % (m.group(1).lower(), m.group(2))
        if k in SETS: return k
    return ''
def equipo(l):
    r = []
    for p in l.get('Party', []):
        n = A.get(p['Data']['m_PathID'], '').lower()
        r.append({'id': n if n in NUESTRAS else '', 'nv': p.get('Level', 5)})
    return r
dialogos = []
i = 1
while 'LUMEN_%d_GREETING' % i in SP:
    dialogos.append([SP['LUMEN_%d_GREETING' % i], SP.get('LUMEN_%d_POSTBATTLE' % i, '')]); i += 1
rivales = []
for l in L:
    sp = sprite(l); eq = equipo(l)
    if not sp or not eq: continue
    reg = re.match(r'([a-z]+?)lumen', sp).group(1)
    rivales.append({'id': l['m_Name'], 'nombre': l.get('Name') or '', 'region': reg, 'sprite': sp, 'equipo': eq, 'dinero': l.get('MoneyDrop', 100)})
REG = {'Memorenia': 'memorenia', 'Speranova': 'speranova', 'Mirasilva': 'mirasilva', 'Costa Linda': 'costalinda', 'Paradine': 'paradine', 'Altipetra': 'altipetra',
       'Volteria': 'voltar', 'Arsilia': 'arsilia', 'Magnolia': 'magnolia', 'Geodron': 'altipetra', 'Chakram': 'mirasilva', 'Hellflamers': 'voltar', 'Anomali': 'paradine', 'Glacial': 'memorenia'}
camps = []
for s in S:
    if s['m_Name'] not in REG: continue
    logo = G2P.get(s['_squadronLogoReference']['m_AssetGUID'], '')
    src = '/home/claude/extract/uipng/' + logo[len('Assets/UI/'):] if logo else ''
    if not os.path.exists(src): continue
    dst = 'assets/lumen/logo_%s.png' % re.sub(r'[^a-z]', '', s['m_Name'].lower())
    im = Image.open(src).convert('RGBA'); im.thumbnail((256, 256), Image.LANCZOS); im.save(G + dst)
    reg = REG[s['m_Name']]
    sprites = sorted(x for x in SETS if x.startswith(reg + 'lumen'))
    cb = P.get(s['CampBoss']['m_PathID'], {})
    miembros = [P[m['m_PathID']] for m in s['Members'] + s['Ranks'] if m['m_PathID'] in P]
    eq = equipo(cb) if cb else []
    for m in miembros[:3]: eq += equipo(m)[:2]
    g = s.get('SquadronGradient', {}).get('key0', {})
    camps.append({'id': s['m_Name'], 'nombre': s['m_Name'], 'capitan': cb.get('Name') or 'Capitán', 'logo': 'res://' + dst, 'sprites': sprites,
                  'equipo': eq, 'color': [g.get('r', 1), g.get('g', 1), g.get('b', 1)]})
json.dump({'rivales': rivales, 'dialogos': dialogos, 'campamentos': camps}, open(G + 'data/lumen.json', 'w'), ensure_ascii=False, indent=1)
print('rivales', len(rivales), 'dialogos', len(dialogos), 'campamentos', len(camps), [c['capitan'] for c in camps])
