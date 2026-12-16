# 0.15: compila los grafos de eventos originales (EventGraph de LumenTale) a JSON compacto para el intérprete del juego.
# Entrada: /home/claude/extract/ev (grafos extraídos con extraer2.py), loc es/it, wwise_guid.json, db.
# Salida: data/eventos/<id>.json, data/historia.json (capítulo 1, misiones, tutoriales) y assets/historia/*.
import json, os, re, shutil, sys
from PIL import Image
EV = '/home/claude/extract/ev/'; G = '/home/claude/animonsurvivor/'; UI = '/home/claude/extract/uipng/'
L = json.load(open('/home/claude/extract/loc/es.json')); I = json.load(open('/home/claude/extract/loc/it.json'))
W = {k.upper(): v for k, v in json.load(open('/home/claude/extract/wwise_guid.json')).items()}
IDX = json.load(open(EV + '_indice.json'))
NUESTRAS = {a['id']: a for a in json.load(open(G + 'data/animon.json'))['animon']}
AUDIO = json.load(open(G + 'data/audio.json'))
def norm(s): return re.sub(r'\s+', ' ', re.sub(r'<[^>]*>', '', s or '')).strip().lower()
IT2ES = {}
for tabla in ('DIALOGUE', 'CHOICES', 'NAMES', 'TUTORIAL'):
    for k, v in I.get(tabla, {}).items():
        if k in L.get(tabla, {}) and v: IT2ES.setdefault(norm(v), L[tabla][k])
for k, v in L['CHOICES'].items(): IT2ES.setdefault(norm(k), v)
for k, v in L['NAMES'].items(): IT2ES.setdefault(norm(k), v)
D = L['DIALOGUE']
sin_trad = [0, 0]
def limpiar(t):
    t = t or ''
    t = re.sub(r'<color=(#[0-9a-fA-F]{6,8})>', r'[color=\1]', t).replace('</color>', '[/color]')
    t = re.sub(r'<h>(.*?)<h>', r'[color=#ffd36b]\1[/color]', t)
    t = t.replace('<i>', '[i]').replace('</i>', '[/i]').replace('<b>', '[b]').replace('</b>', '[/b]')
    t = re.sub(r'<[^>]*>', '', t)
    return t.strip()
def es_txt(m):
    sin_trad[1] += 1
    for k in (m.get('LocalizationGUID'), m.get('MessageGUID')):
        if k and k in D: return limpiar(D[k])
    r = IT2ES.get(norm(m.get('Message')))
    if r: return limpiar(r)
    sin_trad[0] += 1
    return limpiar(m.get('Message'))
def es_corto(s):
    return limpiar(IT2ES.get(norm(s), s))
MUG = {}
def mug(ref):
    p = (ref or {}).get('path') if isinstance(ref, dict) else None
    if not p or not p.startswith('Assets/UI/Mugshots/'): return ''
    src = UI + p[len('Assets/UI/'):]
    if not os.path.exists(src): return ''
    n = os.path.basename(p)
    if n not in MUG:
        os.makedirs(G + 'assets/historia/mug', exist_ok=True)
        im = Image.open(src).convert('RGBA'); im.thumbnail((384, 384), Image.LANCZOS); im.save(G + 'assets/historia/mug/' + n)
        MUG[n] = 'res://assets/historia/mug/' + n
    return MUG[n]
def img(p, carpeta, tam=1280):
    if not p: return ''
    src = UI + p[len('Assets/UI/'):]
    if not os.path.exists(src): return ''
    os.makedirs(G + 'assets/historia/' + carpeta, exist_ok=True)
    n = os.path.basename(p).replace(' ', '_')
    dst = G + 'assets/historia/%s/%s' % (carpeta, n)
    if not os.path.exists(dst):
        im = Image.open(src).convert('RGBA'); im.thumbnail((tam, tam), Image.LANCZOS); im.save(dst)
    return 'res://assets/historia/%s/%s' % (carpeta, n)
# música: estados Wwise -> claves de audio.json
MUSICA = {'In_EVENT_Game_Intro': 'ev_game_intro', 'In_EVENT_Intro': 'ev_intro', 'In_EVENT_MemoryReset': 'ev_memoryreset', 'In_EVENT_Encounter_Julia': 'ev_encounter_julia',
          'In_EVENT_Danger_Common': 'ev_danger_common', 'In_EVENT_Danger_Normal': 'ev_danger_normal', 'In_EVENT_Danger_Soft': 'ev_danger_soft', 'In_EVENT_Tensione': 'ev_tensione',
          'In_EVENT_Ending_Happy': 'ev_ending_happy', 'In_EVENT_Ending_Sad': 'ev_ending_sad', 'In_EVENT_KapanDeath': 'ev_kapandeath', 'In_LabKapan': 'lab_kapan',
          'In_IrisHamlet': 'borgo_iride', 'In_IrisHamletPostDestroyed': 'borgo_iride_destruido', 'In_Battle_Tutorial': 'batalla_tutorial', 'In_Battle_Iotamor': 'batalla_iotamor',
          'In_Battle_Pymant': 'batalla_pymant', 'In_Battle_Lumen': 'batalla_lumen', 'In_Battle_Niki': 'batalla_niki', 'In_Area_01': 'zona01_dia'}
def musica(guid):
    n = W.get(str(guid or '').upper(), '')
    return MUSICA.get(n, '')
def sfx(guid):
    n = W.get(str(guid or '').upper(), '')
    if n == 'Play_Cry': return ''
    k = re.sub(r'[^a-z0-9_]', '', n[5:].lower()) if n.startswith('Play_') else ''
    return k if k in AUDIO['sfx'] else ''
# especies originales -> nuestras (o sustituta del mismo tipo elemental)
ADATA = {a['m_Name']: a for a in json.load(open('/home/claude/extract/db/AnimonData.json'))}
def especie(nombre):
    n = (nombre or '').lower()
    return n if n in NUESTRAS else ''
SUST = {}  # 0.20: Iotamor y Pymant ya tienen sus sprites (tools/personajes/jefes_historia.py); antes: fulgaze y lobstrike
def sustituta(nombre):
    if nombre in SUST: return SUST[nombre]
    a = ADATA.get(nombre)
    tipo = None
    if a:
        for k in ('Type2', 'EleType'):
            if k in a: tipo = a[k]
    cands = [x for x in NUESTRAS.values() if tipo is not None and len(x['tipos']) > 1 and int(x['tipos'][1]) == int(tipo)]
    if not cands: cands = list(NUESTRAS.values())
    cands.sort(key=lambda x: -sum(x.get('stats', [0]) if isinstance(x.get('stats'), list) else [0]))
    return cands[0]['id']
# 1.1: combates Lumen de Magnolia (StartLumenBattleFromDataAction): el Lumen rival se juega como combate con jefe
LUMEN = {l['_guid']: l for l in json.load(open('/home/claude/extract/db/LumenData.json'))}
APID = {a['_pid']: a['m_Name'].lower() for a in json.load(open('/home/claude/extract/db/AnimonData.json'))}
RIVAL = {'7.3': 'Rezza', '13.1': 'Rezza', '13.2': 'Berta', '13.3': 'Iena', '13.4': 'Liza', '13.5': 'Vela', '13.6': 'Cinque', '13.7': 'Timo', '13.8': 'Pepper', '13.9': 'Noemi'}
NOMBRES = {'AL MatchLumen 1': 'Rival del torneo', 'AL MatchLumen 2': 'Rival del torneo', 'AL MatchLumen 3': 'Rival del torneo', 'AL GuardGuardingPrisonEntrance': 'Guardia de la prisión', 'VT MatchLumen 1': 'Rival del torneo', 'VT MatchLumen 2': 'Rival del torneo', 'VT MatchLumen 3': 'Rival del torneo', 'SP MatchLumen 1': 'Rival del torneo', 'SP MatchLumen 2': 'Rival del torneo', 'SP MatchLumen 3': 'Rival del torneo', 'SP Scienziato 1': 'Científico', 'MatchLumen1a': 'Rival del torneo', 'MatchLumen1b': 'Rival del torneo', 'MatchLumen2': 'Rival del torneo', 'MatchLumen3': 'Rival del torneo', 'MS MatchLumen 1': 'Rival del torneo', 'MS MatchLumen 2': 'Rival del torneo', 'MS MatchLumen 3': 'Rival del torneo', 'CL MatchLumen 1a': 'Rival del torneo', 'CL MatchLumen 1b': 'Rival del torneo', 'CL MatchLumen 2': 'Rival del torneo', 'CL MatchLumen 3': 'Rival del torneo', 'MG AARI Grunt 26': 'Grunt de AARI', 'MG Stadium Grunt': 'Grunt del estadio', 'MG Eman': 'Eman', 'MG Kines': 'Kines'}
GRAFO_ACTUAL = ['']
def lumen_combate(n):
    l = LUMEN.get((n.get('Opponent') or {}).get('LumenGUID', ''))
    if not l: return None
    party = [(APID.get(p['Data']['m_PathID'], ''), int(p.get('Level', 5))) for p in l.get('Party', [])]
    conocidas = [(e, nv) for e, nv in party if e in NUESTRAS]
    if not conocidas: return None
    # el "jefe" es el último de su equipo que tengamos (suele ser el más fuerte); los demás salen de escolta
    jefe, nv = conocidas[-1]
    m = re.search(r'(?:MG|CL|MS|PD)_Main_(\d+\.\d+)', GRAFO_ACTUAL[0])
    nombre = es_corto(l.get('Name') or '') or RIVAL.get(m.group(1) if m else '', '') or l['m_Name'].replace('_', ' ')
    nombre = NOMBRES.get(nombre, re.sub(r'^(MG|CL|MS|PD|SP) ', '', nombre))
    mx = max(nv for _, nv in conocidas)
    return {'t': 'combate', 'tipo': 'jefe', 'jefe': jefe, 'nombre': nombre, 'sustituto': False, 'nivel': max(6, min(16, mx // 5)),
            'especies': sorted({e for e, _ in conocidas}), 'lumen': True, 'musica': musica(n.get('CustomBGM'))}
CONV = {}
SALTAR = set()
def nodo(n):
    t = n['t']; r = None
    if t == 'DialogueAction':
        lin = [{'txt': es_txt(m), 'mug': mug(m.get('MugshotAssetReference'))} for m in n.get('Dialogue_Messages', []) if (m.get('Message') or '').strip()]
        nom = n.get('NameOverride') or n.get('Name') or ''
        r = {'t': 'dialogo', 'nombre': es_corto(nom), 'lineas': lin}
        if n.get('Answers'): r['opciones'] = [es_corto(a) for a in n['Answers']]
        if not lin and not n.get('Answers'): return None
    elif t == 'FadeAction':
        c = n.get('FadeColor', {})
        r = {'t': 'fundido', 'tipo': n.get('FadeType', 0), 'color': [c.get('r', 0), c.get('g', 0), c.get('b', 0), c.get('a', 1)], 'alfa': n.get('TargetAlpha', 1), 'dur': n.get('TimeToFade', 0.5), 'esperar': bool(n.get('WaitForEnd', 1))}
    elif t == 'WaitAction': r = {'t': 'espera', 'seg': n.get('Time', 0.5)}
    elif t == 'WwiseAudioAction':
        ct = n.get('controlType', 0)
        if ct in (2, 3) and musica(n.get('State')): r = {'t': 'musica', 'k': musica(n.get('State'))}
        elif ct in (4, 9): r = {'t': 'musica', 'k': ''}
        elif sfx(n.get('Event')): r = {'t': 'sfx', 'k': sfx(n.get('Event'))}
        else: return None
    elif t == 'FadeVolumeAction': r = {'t': 'volumen', 'v': n.get('TargetVolume', n.get('Volume', 0.0)), 'dur': n.get('TimeToChange', 1.0)}
    elif t == 'CameraShakeAction': r = {'t': 'sacudida', 'dur': n.get('Time', 0.3)}
    elif t == 'AnimatorOperationAction': r = {'t': 'anim', 'p': n.get('Parameter', '')}
    elif t in ('SetBoolVariableAction', 'SetIntVariableAction'): r = {'t': 'var', 'v': n.get('Variable'), 'x': n.get('Value', n.get('State', 1))}
    elif t == 'SetSelfSwitchAction': r = {'t': 'var', 'v': '_self%s' % n.get('SelfSwitch', 0), 'x': n.get('State', 1)}
    elif t in ('BranchAction', 'BranchANDAction'):
        conds = []
        rid = {x['rid']: x for x in n.get('references', {}).get('RefIds', [])}
        for c in n.get('Conditions', []):
            x = rid.get(c.get('rid'), {}); d = x.get('data', {})
            conds.append({'c': x.get('type', {}).get('class', ''), 'v': d.get('Variable', '_self%s' % d.get('SelfSwitch', 0)), 'chk': d.get('Check', d.get('State', 1)), 'x': d.get('Value', 0)})
        r = {'t': 'rama', 'y': t == 'BranchANDAction', 'conds': conds}
    elif t == 'DisplayTutorialAction': r = {'t': 'tutorial', 'k': n.get('Tutorial', '')}
    elif t == 'DisplayFlashbackAction': r = {'t': 'flashback', 'img': img((n.get('FlashbackImageRef') or {}).get('path'), 'flash'), 'dur': n.get('Time', 1.0)}
    elif t == 'HideFlashbackAction': r = {'t': 'flashback', 'img': '', 'dur': n.get('Time', 1.0)}
    # 1.0: imagen de historia (MAIN_22: Assets/Pictures/Landscape.png -> assets/historia/landscape.jpg) como un flashback
    elif t == 'ShowPictureAction': r = {'t': 'flashback', 'img': 'res://assets/historia/landscape.jpg', 'dur': n.get('TimeToAppear', 0.5)}
    elif t == 'FadePictureAction': r = {'t': 'flashback', 'img': '', 'dur': n.get('FadeTime', 0.8)}
    elif t == 'PlayIntroBootAction': r = {'t': 'arranque'}
    elif t == 'ObtainQuestAction': r = {'t': 'mision', 'q': n.get('QuestGraph', ''), 'op': 'obtener'}
    elif t == 'QuestOperationAction': r = {'t': 'mision', 'q': n.get('QuestGraph', ''), 'op': 'avanzar', 'obj': n.get('ObjectiveID', '')}
    elif t == 'ChangeTimeAction': r = {'t': 'hora', 'h': n.get('Time', 12)}
    elif t == 'TeleportAction':
        m = (n.get('TargetMap') or {}).get('mapa', '')
        r = {'t': 'lugar', 'mapa': m}
    elif t == 'AddItemAction': r = {'t': 'objeto', 'nombre': es_corto(n.get('Item', '')), 'n': n.get('Amount', 1)}
    elif t == 'AddAnimonAction': r = {'t': 'nada'}
    elif t in ('BossBattleAction', 'StartBattleAction', 'StartTutorialBattleAction'):
        if t == 'BossBattleAction':
            jefe = n.get('BossData', '')
            r = {'t': 'combate', 'tipo': 'jefe', 'jefe': especie(jefe) or sustituta(jefe), 'nombre': jefe, 'sustituto': not especie(jefe), 'nivel': min(18, n.get('BossLevel', 8)), 'musica': musica(n.get('CustomBGM'))}
        elif t == 'StartBattleAction':
            esp = [especie(e.get('_data')) for e in n.get('Encounter', [])]
            esp = [e for e in esp if e]
            r = {'t': 'combate', 'tipo': 'salvaje', 'especies': sorted(set(esp)), 'cantidad': 12 * max(1, len(n.get('Encounter', []))), 'musica': ''}
        else:
            e = especie(n.get('Encounter', ''))
            r = {'t': 'combate', 'tipo': 'tutorial', 'especies': [e] if e else [], 'cantidad': 25, 'musica': musica(n.get('CustomBGM')) or 'batalla_tutorial'}
    elif t == 'StartLumenBattleFromDataAction':
        r = lumen_combate(n)
        if r is None: return None
    else:
        return None
    return r
def compilar(nombre):
    d = json.load(open(EV + IDX[nombre]))
    GRAFO_ACTUAL[0] = nombre
    N = d['nodos']; out = {}
    conv = {k: nodo(v) for k, v in N.items()}
    def sig(k, vis=None):
        # salta nodos sin efecto siguiendo su salida "Next" (o la única que tengan)
        vis = vis or set()
        while k is not None and conv.get(k) is None:
            if k in vis or k not in N: return None
            vis.add(k)
            s = N[k]['sal']
            nx = s.get('Next') or (list(s.values())[0] if len(s) == 1 else None)
            k = nx[0] if nx else None
        return k
    for k, v in conv.items():
        if v is None: continue
        s = {}
        for p, ts in N[k]['sal'].items():
            dst = [sig(x) for x in ts]
            dst = [x for x in dst if x]
            if dst: s[p] = dst
        v['s'] = s
        out[k] = v
    ini = [sig(x) for x in d['inicio']]
    ini = [x for x in ini if x]
    # Un evento original tiene varias "páginas" (cadenas que el mapa dispara al hablar o al cambiar de estado).
    # Para la historia se encadenan en orden, sin repetir las que empiezan igual ni las ya alcanzables.
    def alcanzables(h):
        vis = set(); pila = [h]
        while pila:
            k = pila.pop()
            if k in vis or k not in out: continue
            vis.add(k)
            for ts in out[k]['s'].values(): pila.extend(ts)
        return vis
    def firma(h):
        for k in sorted(alcanzables(h), key=lambda x: 0):
            pass
        k = h; vis = set()
        while k and k not in vis:
            vis.add(k); v = out[k]
            if v['t'] == 'dialogo' and v['lineas']: return v['lineas'][0]['txt']
            nx = v['s'].get('Next') or (list(v['s'].values())[0] if v['s'] else None)
            k = nx[0] if nx else None
        return h
    cadenas = []; vistos = set(); firmas = set()
    for h in ini:
        if h in vistos: continue
        f = firma(h)
        if f in firmas: continue
        firmas.add(f); cadenas.append(h); vistos |= alcanzables(h)
    return {'id': nombre, 'inicio': cadenas, 'paginas': len(cadenas), 'n': out}
if __name__ == '__main__':
    os.makedirs(G + 'data/eventos', exist_ok=True)
    cap1 = ['Interactibles_TV', 'MAIN_0_BI_Game Start Shorter', 'MAIN_2_BR_AlesFindsTrey', 'MAIN_3_BI_IntroBootTrey', 'MAIN_4_BI_AlesRunsAway', 'MAIN_5_BI_TreyJustLeftLab_Cutscene',
            'MAIN_5.1_BI_SeenAles', 'MAIN_6_BI_FoundAles', 'MAIN_7_BI_TreyDefeatedSmellwings', 'MAIN_8_BI_TreyGoToSleep', 'MAIN_8.5_BR_NightInterlude', 'MAIN_9_BI_MaxEncounter',
            'MAIN_10_BI_FirstTimeAnispace', 'MAIN_11_BI_BackToKapanAfterStarter', 'MAIN_12_BI_SendTreyExploration', 'BR_MAIN_12.5_4_Barrels_WithTutorial', 'BR_Main_12.5_5_HolokenTutorial',
            'BR_MAIN_12.5_6_DefeatedSmellwings', 'BR_MAIN_12.5_7_ToxigallFight_New', 'MAIN_13_BI_BackToKapanLab', 'MAIN_14_BI_GoToIotamor', 'MAIN_15_BR_IotamorBossBattle',
            'MAIN_16_BID_FoundDestroyed', 'MAIN_16.1_BID_KapanStoryNode', 'MAIN_17_BID_BossPymant', 'MAIN_18_BIDP_WakeAfterBoss', 'MAIN_19_BIDP_FinalAlesTalk',
            'MAIN_20_BIDP_TreyDecision', 'MAIN_21_BIDP_TreyMeetsJulia', 'MAIN_22_BIDP_TreySetsOut', 'MAIN_23_PC_JuliaSquadronTutorial', 'NEW_Main_24_AfterWinVsSquadron']
    def _clave(k):
        m = re.match(r'MG_Main_(\d+)(?:\.(\d+))?', k)
        return (int(m.group(1)), int(m.group(2) or 0), k)
    # 1.1: capítulo 2 (Magnolia): MG_Main_* en el orden de su numeración; los de 3 nodos (bloqueos/puntos de reaparición) no cuentan
    cap2 = [k for k in sorted((k for k in IDX if k.startswith('MG_Main')), key=_clave) if len(json.load(open(EV + IDX[k]))['nodos']) > 3]
    # 1.2: capítulo 3 (Costa Linda), en el orden de la historia original
    cap3 = ['CL_Main_1_EnteringCity', 'CL_Main_2_MeetNipo', 'CL_Main_3_Auto', 'CL_Main_3_1_Minigame', 'CL_Main_3_2_HideAndSeek', 'CL_Main_3_3_LumenBattle', 'CL_Main_4_Sunset', 'CL_Main_5_ChaosInCity',
            'CL_Main_5_Fight1', 'CL_Main_5_Fight2', 'CL_Main_5_Fight3', 'CL_Main_5_Fight4', 'CL_Main_5_Iena', 'CL_Main_6a_NipoAtPier', 'CL_Main_6b_OnShip', 'CL_Main_7_AfterBossBattle',
            'CL_Main_8_Morning', 'CL_Main_9a_Nipo', 'CL_Main_9b_Match', 'CL_Main_9c_PostMatch1', 'CL_Main_10_PostMatch']
    # 1.3: capítulo 4 (Mirasilva)
    cap4 = ['MS_Main_1_EnterCity', 'MS_Main_2_MeetBaza', 'MS_Main_3.1_Grotto1', 'MS_Main_3.2_Grotto2', 'MS_Main_4_AfterGrotto', 'MS_Main_5_MeetMango', 'MS_Main_7.1_TalkToArbor', 'MS_Main_7.2_SaveNada',
            'MS_Main_7.3_FightRezza', 'MS_Main_7.4_FightMango', 'MS_Main_7.5b_FightBaza', 'MS_Main_8_PostBaza', 'MS_Main_9a_Match', 'MS_Main_9b_PostMatch']
    # 1.6: capítulo 5 (Paradine), en el orden de la historia original
    cap5 = ['PD_Main_1_EnteringCity', 'PD_Main_2_Tour1', 'PD_Main_3_Tour2', 'PD_Main_4_Tour3', 'PD_Main_5_Tour4', 'PD_Main_6_OutsideLumenClub', 'PD_Main_7_Match1', 'NEW_PD_Main_7.5_Barracks',
            'NEW_PD_Main_7.5_Shakes', 'PD_Main_8_RescuingResidential', 'PD_Main_8_RescuingAgriculture', 'PD_Main_8_RescuingIndustrial', 'PD_Main_9.1_RescuedAll', 'PD_Main_9.2.1_EnterEdenHeart',
            'PD_Main_9.2_InsideEdenHeart', 'PD_Main_9.2b', 'PD_Main_10_Match2']
    # 1.7: capítulo 6 (Speranova): SP_Main_* en el orden de su numeración
    def _clave_sp(k):
        m = re.match(r'SP_Main_(\d+)([a-z]?)', k)
        return (int(m.group(1)), m.group(2), k)
    cap6 = [k for k in sorted((k for k in IDX if re.match(r'SP_Main_\d', k) and 'OLD' not in k and k != 'SP_Main_12_ServerRoom'), key=_clave_sp) if len(json.load(open(EV + IDX[k]))['nodos']) > 3]
    # 1.8: capítulo 7 (Voltar): VL_Main_* por numeración (7.0, 7.1, 7.2, 8.2...)
    def _clave_vl(k):
        m = re.match(r'VL_Main_(\d+(?:\.\d+)?)_?(.*)', k)
        return (float(m.group(1)), k)
    cap7 = sorted((k for k in IDX if re.match(r'VL_Main_\d', k) and 'OLD' not in k and len(json.load(open(EV + IDX[k]))['nodos']) > 3), key=_clave_vl)
    # 1.9: capítulo 8 (Altipetra): AP_Main_* por numeración
    cap8 = sorted((k for k in IDX if re.match(r'AP_Main_\d', k) and 'OLD' not in k and len(json.load(open(EV + IDX[k]))['nodos']) > 3), key=lambda k: (float(re.match(r'AP_Main_(\d+(?:\.\d+)?)', k).group(1)), k))
    # 1.10: capítulo 9 (Arsilia): AL_Main_* por numeración jerárquica (9.2.1 < 9.2.10 < 9.3 ...)
    def _clave_al(k):
        m = re.match(r'AL_Main_(\d+(?:\.\d+)*)([a-z]?)', k)
        return ([int(x) for x in m.group(1).split('.')], m.group(2), k)
    cap9 = sorted((k for k in IDX if re.match(r'AL_Main_\d', k) and 'OLD' not in k and len(json.load(open(EV + IDX[k]))['nodos']) > 3), key=_clave_al)
    # 1.11: capítulo 10 (Memorenia): MR_Main_* por numeración
    cap10 = sorted((k for k in IDX if re.match(r'MR_Main_\d', k) and 'OLD' not in k and len(json.load(open(EV + IDX[k]))['nodos']) > 3), key=lambda k: ([int(x) for x in re.match(r'MR_Main_(\d+(?:\.\d+)*)', k).group(1).split('.')], k))
    pasos = []; pasos2 = []; pasos3 = []; pasos4 = []; pasos5 = []; pasos6 = []; pasos7 = []; pasos8 = []; pasos9 = []; pasos10 = []; quests = set(); tutos = set(); tot = 0
    for nm in cap1 + cap2 + cap3 + cap4 + cap5 + cap6 + cap7 + cap8 + cap9 + cap10:
        c = compilar(nm)
        fid = re.sub(r'[^a-z0-9_.]', '_', nm.lower())
        json.dump(c, open(G + 'data/eventos/%s.json' % fid, 'w'), ensure_ascii=False, separators=(',', ':'))
        tot += len(c['n'])
        for v in c['n'].values():
            if v['t'] == 'mision': quests.add(v['q'])
            if v['t'] == 'tutorial': tutos.add(v['k'])
        (pasos10 if nm in cap10 else pasos9 if nm in cap9 else pasos8 if nm in cap8 else pasos7 if nm in cap7 else pasos6 if nm in cap6 else pasos5 if nm in cap5 else pasos4 if nm in cap4 else pasos3 if nm in cap3 else pasos2 if nm in cap2 else pasos).append(fid)
    # misiones originales (QuestNodeGraph)
    Q = {}
    for q in sorted(quests):
        if q not in IDX: continue
        d = json.load(open(EV + IDX[q])); e = d['extra']; gid = e.get('_questGraphID', '')
        estados = {}
        for v in d['nodos'].values():
            sid = v.get('StateID', '')
            txt = ''
            for k, t in L['QUEST_OBJECTIVES'].items():
                if k.startswith('quest_state_%s_' % sid): txt = t; break
            for ob in v.get('Objectives', []) or []:
                estados[ob.get('INCREASABLE_ID') or ob.get('_objectiveID')] = limpiar(txt or es_corto(v.get('QuestState', '')))
            if v.get('StateID') and not v.get('Objectives'): estados['_' + sid] = limpiar(txt)
        Q[q] = {'nombre': L['QUEST'].get('quest_name_' + gid, es_corto(e.get('QuestName', q))), 'desc': limpiar(L['QUEST_DESCRIPTIONS'].get('quest_desc_' + gid, es_corto(e.get('QuestDescription', '')))),
                'dinero': e.get('MoneyReward', 0), 'objetivos': estados}
    # tutoriales: páginas (texto original + imagen original)
    TP = {'TreyTutorial': (['TREY_TUTORIAL_1', 'TREY_TUTORIAL_2', 'TREY_TUTORIAL_3'], ['TutorialTrey_2', 'TutorialTrey_2', 'TutorialTrey_3'], 'TITLE_TREY_TUTORIAL'),
          'TreyPart2': (['TREY_TUTORIAL_PT2_1', 'TREY_TUTORIAL_PT2_2', 'TREY_TUTORIAL_PT2_3'], ['TutorialTrey_Part2_3'] * 3, 'TITLE_TREY2_TUTORIAL'),
          'AnimonTutorial': (['ANIMON_TUTORIAL-1'], ['Animon-1'], 'TITLE_ANIMON_TUTORIAL'),
          'LumenTutorial': (['LUMEN_TUTORIAL-1'], ['Lumen-TutorialImage'], 'TITLE_LUMEN_TUTORIAL'),
          'Quests': (['QUEST_1', 'QUEST_2'], ['Quests-Intro', 'Quest-Map'], 'Quests'),
          'ItemTutorial': (['ITEM_TUTORIAL-1', 'ITEM_TUTORIAL-2'], ['ItemTutorial-1', 'ItemTutorial-2'], 'TITLE_ITEM_TUTORIAL'),
          'GeoTutorial': (['GEO_TUTORIAL-1', 'GEO_TUTORIAL-2'], ['GeoTutorial-1', 'GeoTutorial-2'], 'TITLE_HOLOKEN_GEO_TUTORIAL'),
          'Interactibles': (['INTERACTIBLES_1'], ['Interactibles-1'], 'Interactibles'),
          'LMD_Tutorial': (['LMD_TUTORIAL-1', 'LMD_TUTORIAL-2', 'LMD_TUTORIAL-3'], ['LMD-1', 'LMD-2', 'LMD-4'], 'TITLE_LMD_TUTORIAL'),
          'CampsTutorial': (['CAMPS_TUTORIAL-1', 'CAMPS_TUTORIAL-2', 'CAMPS_TUTORIAL-3', 'CAMPS_TUTORIAL-4'], ['Camps-1', 'Camps-2', 'Camps-3', 'Camps-4'], 'TITLE_CAMPS_TUTORIAL')}
    T = L['TUTORIAL']; TUT = {}
    for k, (txts, ims, tit) in TP.items():
        TUT[k] = {'titulo': limpiar(T.get(tit, k)), 'paginas': [{'txt': limpiar(T.get(a, '')), 'img': img('Assets/UI/Tutorials/%s.png' % b, 'tutorial', 1024)} for a, b in zip(txts, ims)]}
    # documental de la intro (televisor de Ales): paneles por parámetro del animador
    intro = {k: img('Assets/UI/Arts/Intro/%s.png' % k, 'intro') for k in ['Intro_Paper_BG', 'Intro_Env_Back', 'Intro_Env_Fountain', 'Intro_Clouds', 'Intro_Scene_1', 'Intro_Scene_2', 'Intro_Scene_3', 'Intro_Scene_4', 'Intro_Scene_6']}
    finales = {k: img('Assets/UI/Arts/%s.png' % k, 'final') for k in ['Game_Ending_Good', 'Game_Ending_Neutral', 'Game_Ending_Neutral_wKapan']}
    ui = {'caja': img('Assets/UI/HUD/TextBox/BG.png', 'ui'), 'nombre': img('Assets/UI/HUD/TextBox/NameField.png', 'ui'), 'mug_fondo': img('Assets/UI/Dialogue_mugshot_Background.png', 'ui', 512), 'mug_interior': img('Assets/UI/Dialogue_mugshot_interior.png', 'ui', 512), 'mision': img('Assets/UI/Main quest Icon.png', 'ui', 128)}
    print('sin traducir %d de %d líneas' % tuple(sin_trad), 'nodos', tot, 'mugshots', len(MUG), 'misiones', len(Q), 'tutoriales sin datos', sorted(tutos - set(TUT)))
    json.dump({'pasos': pasos, 'cap2': {'nombre': 'Magnolia', 'pasos': pasos2}, 'cap3': {'nombre': 'Costa Linda', 'pasos': pasos3}, 'cap4': {'nombre': 'Mirasilva', 'pasos': pasos4}, 'cap5': {'nombre': 'Paradine', 'pasos': pasos5}, 'cap6': {'nombre': 'Speranova', 'pasos': pasos6}, 'cap7': {'nombre': 'Voltar', 'pasos': pasos7}, 'cap8': {'nombre': 'Altipetra', 'pasos': pasos8}, 'cap9': {'nombre': 'Arsilia', 'pasos': pasos9}, 'cap10': {'nombre': 'Memorenia', 'pasos': pasos10}, 'misiones': Q, 'tutoriales': TUT, 'intro': intro, 'finales': finales, 'ui': ui}, open(G + 'data/historia_datos.json', 'w'), ensure_ascii=False, indent=1)
