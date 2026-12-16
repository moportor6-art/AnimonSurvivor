#!/bin/bash
# uso: rebake_res.sh <id> <ppu>  -> re-hornea el mapa de ciudad <id> a <ppu> px/unidad en assets/mapas/<id> (zona, 3D, vegetación, inicio)
ID=$1; PPU=$2; A=/home/claude/animonsurvivor; B=/home/claude/bake
case $ID in
 speranova1) EX=/tmp/sp_Main; R="-400 -500 400 230"; PT="0,60"; PRE="Assets/Prefabs/MapPrefabs/Speranova/Speranova_Map.prefab"; AGUA=0;;
 voltar1) EX=/tmp/vl_Main; R="-200 -130 250 260"; PT="0,-75"; PRE="Assets/Prefabs/MapPrefabs/Voltar/Voltar_Map.prefab"; AGUA=0;;
 altipetra1) EX=/tmp/ap_Outside; R="-55 -127 393 131"; PT="197,24"; PRE="Assets/Prefabs/MapPrefabs/Altipetra/Altipetra_Outside_Map.prefab"; AGUA=1;;
 altipetra2) EX=/tmp/ap_Inside; R="-64 -67 293 105"; PT="70,4"; PRE="Assets/Prefabs/MapPrefabs/Altipetra/Altipetra_Inside_Map.prefab"; AGUA=1;;
 arsilia1) EX=/tmp/al_Main; R="-455 -184 105 457"; PT="-324,50"; PRE="Assets/Prefabs/Maps/Arsilia City/Arsilia City.prefab"; AGUA=1;;
 memorenia1) EX=/tmp/mr_Main; R="-390 -230 390 290"; PT="-12,128"; PRE="Assets/Prefabs/Maps/Memorenia/Memorenia.prefab"; AGUA=1;;
esac
ZO=/tmp/rh_${ID}_$PPU; rm -rf $ZO; mkdir -p $ZO
cd $B
ALTO_MIN=1000 PEND=6 RECORTADO=1 PUNTO=$PT python3 zona.py $EX $ID $R $PPU $ZO 2>&1 | tail -n 1
[ $AGUA = 1 ] && python3 agua_color.py $ZO
cd $A
python3 tools/hornear/empaquetar.py $ZO assets/mapas/$ID 2>&1 | tail -n 1
PPU=$PPU $B/hornear3d_mapa.sh $ID $EX $ZO 2>&1 | tail -n 1
python3 tools/vegetacion/veg.py "$PRE" assets/mapas/$ID/mapa.json /tmp/vegm_$ID 2>&1 | tail -n 1
python3 tools/vegetacion/compilar_veg_zonas.py $ID 2>&1 | tail -n 1
python3 - <<PY
import json,numpy as np
from PIL import Image
from scipy import ndimage as ndi
Image.MAX_IMAGE_PIXELS=None
x0,z0,x1,z1=[float(v) for v in "$R".split()]; wx,wz=[float(v) for v in "$PT".split(',')]
p='assets/mapas/$ID/mapa.json'; m=json.load(open(p)); c=np.asarray(Image.open('assets/mapas/$ID/colision.png'))>127
f=c.shape[1]/m['ancho']; lab,k=ndi.label(c); sz=ndi.sum(c,lab,range(1,k+1)); ero=ndi.binary_erosion(lab==1+int(np.argmax(sz)),iterations=3); ys,xs=np.nonzero(ero)
ix,iz=(wx-x0)*$PPU*f,(wz-z0)*$PPU*f; i=np.argmin((xs-ix)**2+(ys-iz)**2); m['inicio']=[float(xs[i]/f),float(ys[i]/f)]; json.dump(m,open(p,'w'))
print('$ID ppu',m['ppu'],'ancho',m['ancho'],'alto',m['alto'],'inicio',[round(v) for v in m['inicio']],'caminable %.1f%%'%(100*c.mean()))
PY
du -sh assets/mapas/$ID | tail -n 1
