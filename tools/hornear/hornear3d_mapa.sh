#!/bin/bash
# uso: hornear3d_mapa.sh <idmapa> <dir_export> <dir_zona>  -> 3D ensamblado en assets/mapas/<idmapa>
ID=$1; EX=$2; ZO=$3; A=/home/claude/animonsurvivor
G=/home/claude/godot/Godot_v4.3-stable_linux.x86_64
read x0 z0 x1 z1 <<< "$(python3 -c "import json;m=json.load(open('$A/assets/mapas/$ID/mapa.json'));print(m['x0'],m['z0'],m['x1'],m['z1'])")"
cd /home/claude/bake
python3 compilar.py $EX $x0 $z0 $x1 $z1 0.5 > /dev/null 2>&1; cp $EX/rejilla_h.npy /tmp/h_$ID.npy
xvfb-run -a -s "-screen 0 1280x1024x24" $G --path proj --rendering-driver opengl3 -s hornear3d.gd -- --gltf $EX/mapa_i.gltf --mats $EX --out /tmp/z3d_$ID.png --x0 $x0 --z0 $z0 --x1 $x1 --z1 $z1 --ppu ${PPU:-16} --tile 1000 --cizalla 0.7 --lado 0.8 --corte 10 --pend 0.3 > /tmp/b3d_$ID.log 2>&1
cd $A && python3 tools/hornear/ensamblar_3d.py assets/mapas/$ID /tmp/z3d_$ID.png $ZO/suelo.jpg /tmp/h_$ID.npy && python3 tools/hornear/oclusion.py assets/mapas/$ID | tail -n 1
