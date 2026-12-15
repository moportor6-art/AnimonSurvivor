# Render de audio original (Wwise -> txtp -> wav -> ogg) para Animon Survivor
import os, re, subprocess, json, sys, glob
V='/home/claude/vgmstream/vgmstream/build/cli/vgmstream-cli'
T='/home/claude/audio/ww/txtp/'
OUT='/home/claude/animonsurvivor/assets/audio/'
P='Play_Music (Game_Status=In_Game) (Game_Status=In_Game)'
MUS={
 'titulo':'Play_TitleScreen',
 'zona04_dia':P+'(BGM=In_Area_04) [AmbTimeOfDay=Evening] {r} {m}',
 'zona04_noche':P+'(BGM=In_Area_04) [AmbTimeOfDay=Night] {r} {m}',
 'zona14_dia':P+'(BGM=In_Area_14) [AmbTimeOfDay=Evening]',
 'zona14_noche':P+'(BGM=In_Area_14) [AmbTimeOfDay=Night]',
 'zona18_dia':P+'(BGM=In_Area_18) [AmbTimeOfDay=Evening] {r} {m}',
 'zona18_noche':P+'(BGM=In_Area_18) [AmbTimeOfDay=Night] {r} {m}',
 'zona01_dia':P+'(BGM=In_Area_01) [AmbTimeOfDay=Evening]',
 'zona01_noche':P+'(BGM=In_Area_01) [AmbTimeOfDay=Night] [AnimonNear=Close] {r}',
 'batalla_salvaje':'Play_Music (Game_Status=In_Battle) (BGM=Custom_BGM) (Battle_State=Battle_Normal) (Battle_Type=Wild)[Battle_Action=Normal] {m}',
 'batalla_entrenador':'Play_Music (Game_Status=In_Battle) (BGM=Custom_BGM) (Battle_State=Battle_Normal) (Battle_Type=Trainer)[Battle_Action=Normal] {m}',
 'batalla_capilumen':'Play_Music (Game_Status=In_Battle) (BGM=CUSTOM_BattleBGM) (Battle_State=Battle_Normal) (CUSTOM_BattleBGM=In_Battle_CapiLumen)[Battle_Action=Normal] [Battle_Tarots=Phase1] {m}',
 'batalla_tarots_f1':'Play_Music (Game_Status=In_Battle) (BGM=CUSTOM_BattleBGM) (Battle_State=Battle_Normal) (CUSTOM_BattleBGM=In_Battle_Tarots)[Battle_Action=Normal] [Battle_Tarots=Phase1] {m}',
 'batalla_tarots_f2':'Play_Music (Game_Status=In_Battle) (BGM=CUSTOM_BattleBGM) (Battle_State=Battle_Normal) (CUSTOM_BattleBGM=In_Battle_Tarots)[Battle_Action=Normal] [Battle_Tarots=Phase2] {m}',
 'victoria':'Play_Music (Game_Status=In_Battle) (BGM=Custom_BGM) (Battle_State=Battle_Victory) {m}',
 'derrota':'Play_Music (Game_Status=In_Battle) (BGM=CUSTOM_BattleBGM) (Battle_State=Battle_Lose) {m}',
 'encuentro_morsiver':P+'(BGM=Custom_BGM) (Custom_BGM=In_EVENT_Encounter_Morsiver) {m}',
 'peligro':P+'(BGM=Custom_BGM) (Custom_BGM=In_EVENT_Danger_Common) {m}',
 'tension':P+'(BGM=Custom_BGM) (Custom_BGM=In_EVENT_Tensione) {m}',
 'evolucion':P+'(BGM=Custom_BGM) (Custom_BGM=In_EVENT_AnimonEvolution) {m}',
}
AMB={
 'amb_zona04':'Play_Music (Game_Status=In_Game) (BGM=In_Area_04) {r} {m}',
 'amb_zona14':'Play_Music (Game_Status=In_Game) (BGM=In_Area_13) [Map_Ocean=OceanClose] {r} {m}',
 'amb_zona18':'Play_Music (Game_Status=In_Game) (BGM=In_Area_18) {r} {m}',
 'amb_zona01':'Play_Music (Game_Status=In_Game) (BGM=In_Area_01) [Map_Waterfall=WaterfallFar] {r} {m}',
 'clima_rain':'Play_Music [Weather=Rain]','clima_heavy_rain':'Play_Music [Weather=Storm] {m}','clima_snow':'Play_Music [Weather=Snow]',
 'clima_hail':'Play_Music [Weather=Hail] {m}','clima_ashes_rain':'Play_Music [Weather=RainofAshes]','clima_sandstorm':'Play_Music [Weather=SandStorm]',
 'fuente':'Play_AMB_Source_Fountain','holotabla':'Play_Holoboard_Moving {s} {m}',
}
def meta(f):
    o=subprocess.run([V,'-m',T+f+'.txtp'],capture_output=True,text=True).stdout
    ls=re.search(r'loop start: (\d+)',o); le=re.search(r'loop end: (\d+)',o); sr=re.search(r'sample rate: (\d+)',o)
    return (int(ls.group(1)) if ls else 0, int(le.group(1)) if le else 0, int(sr.group(1)) if sr else 48000)
def render(nombre, f, carpeta, q, mono=False, maxs=None):
    if not os.path.exists(T+f+'.txtp'):
        print('FALTA', nombre, f); return None
    os.makedirs(OUT+carpeta, exist_ok=True)
    wav='/tmp/r_%s.wav'%nombre
    r=subprocess.run([V,'-i','-o',wav,T+f+'.txtp'],capture_output=True,text=True)
    if r.returncode!=0 or not os.path.exists(wav): print('ERR',nombre,r.stderr[-200:]); return None
    ls,le,sr=meta(f)
    cmd=['ffmpeg','-y','-loglevel','error','-i',wav]
    if maxs: cmd+=['-t',str(maxs)]
    if mono: cmd+=['-ac','1']
    cmd+=['-c:a','libvorbis','-q:a',str(q),OUT+carpeta+nombre+'.ogg']
    subprocess.run(cmd,check=True); os.remove(wav)
    return {'archivo':'res://assets/audio/%s%s.ogg'%(carpeta,nombre),'loop_inicio':round(ls/sr,4) if le>ls else 0.0,'evento':f}
res={'musica':{},'ambiente':{},'gritos':{},'skills':{},'sfx':{}}
modo=sys.argv[1] if len(sys.argv)>1 else 'todo'
if modo in('todo','musica'):
    for k,f in MUS.items(): res['musica'][k]=render(k,f,'musica/',3)
    for k,f in AMB.items(): res['ambiente'][k]=render(k,f,'ambiente/',2)
if modo in('todo','sfx','gs'):
    for p in sorted(glob.glob(glob.escape(T+'Play_Cry [Animon_Cry=')+'*')):
        n=re.search(r'Animon_Cry=([^\]]+)',p).group(1); f=os.path.basename(p)[:-5]
        res['gritos'][n.lower()]=render('grito_'+n.lower(),f,'gritos/',3,mono=True,maxs=4)
    for p in sorted(glob.glob(glob.escape(T+'Play_Move [Animon_Moves=')+'*')):
        n=re.search(r'Animon_Moves=([^\]]+)',p).group(1); f=os.path.basename(p)[:-5]
        res['skills'][n]=render('skill_'+n.lower(),f,'skills/',3,mono=True,maxs=5)
    if modo=='gs': pass
    for p in [] if modo=='gs' else sorted(glob.glob(T+'Play_UI_*.txtp')+glob.glob(T+'Play_Holoken_*.txtp')+glob.glob(T+'Play_Item_*.txtp')+[T+x+'.txtp' for x in ['Play_Generic_Evolution_Sounds','Play_Generic_Evolution_Fireworks','Play_Generic_Use_Item','Play_Generic_Explosion','Play_Generic_Ding','Play_Generic_Ding_Wrong','Play_Generic_Anivis_Crystals_Destroyed','Play_Generic_Enter_Battle','Play_Generic_EquipBag','Play_Generic_Unlock_Holoken_Power','Play_Generic_Crafting_Success','Play_Generic_Fountain_Break']]):
        f=os.path.basename(p)[:-5]; n=re.sub(r'[^a-z0-9_]','',re.sub(r'\s.*','',f[5:]).lower())
        if n in res['sfx']: continue
        res['sfx'][n]=render('sfx_'+n,f,'sfx/',3,mono=True,maxs=6)
prev={}
if os.path.exists('/home/claude/audio/render.json'): prev=json.load(open('/home/claude/audio/render.json'))
for k,v in res.items():
    if v: prev[k]=v
json.dump(prev,open('/home/claude/audio/render.json','w'),indent=1,ensure_ascii=False)
print({k:len(v) for k,v in prev.items()})
