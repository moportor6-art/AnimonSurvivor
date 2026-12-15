# Vuelve a hornear solo la imagen del suelo de una zona (mismo recorte y colisiones)
import json, sys, subprocess, os
from PIL import Image
D, ID = sys.argv[1], sys.argv[2]
G='/home/claude/godot/Godot_v4.3-stable_linux.x86_64'
mj=json.load(open('/home/claude/bake/out/%s/mapa.json'%ID))
subprocess.run(["xvfb-run","-a","-s","-screen 0 1280x1024x24",G,"--path","/home/claude/bake/proj","--rendering-driver","opengl3","-s","hornear.gd","--",
  "--gltf",D+"/mapa_i.gltf","--mats",D,"--out","/tmp/zona_%s.png"%ID,"--x0",str(mj['x0']),"--z0",str(mj['z0']),"--x1",str(mj['x1']),"--z1",str(mj['z1']),"--ppu",str(mj['ppu']),"--tile","1000"],check=True,capture_output=True)
im=Image.open("/tmp/zona_%s.png"%ID).convert("RGB")
assert im.size==(mj['ancho'],mj['alto']), (im.size, mj['ancho'], mj['alto'])
dst='/home/claude/animonsurvivor/assets/mapas/%s/'%ID
T=2048
for f in os.listdir(dst):
    if f.startswith('suelo_') and f.endswith('.jpg'): os.remove(dst+f)
for y in range(0,im.height,T):
    for x in range(0,im.width,T):
        im.crop((x,y,min(im.width,x+T),min(im.height,y+T))).save(dst+'suelo_%d_%d.jpg'%(x//T,y//T),quality=88)
m=im.copy(); m.thumbnail((512,512)); m.save(dst+'mini.jpg',quality=85)
im.resize((im.width//4,im.height//4)).save('/tmp/prev_%s.jpg'%ID)
print(ID,'ok',im.size)
