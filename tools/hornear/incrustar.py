# Incrusta las texturas del glTF en el buffer (Godot no carga PNG externos en tiempo de ejecución sin importar)
import json, sys, os
d=sys.argv[1]; g=json.load(open(d+"/mapa.gltf")); buf=bytearray(open(d+"/mapa.bin","rb").read())
for im in g.get("images",[]):
    if "uri" in im:
        data=open(d+"/"+im.pop("uri"),"rb").read()
        while len(buf)%4: buf.append(0)
        g["bufferViews"].append({"buffer":0,"byteOffset":len(buf),"byteLength":len(data)}); buf.extend(data)
        im["bufferView"]=len(g["bufferViews"])-1; im["mimeType"]="image/png"
g["buffers"][0]["byteLength"]=len(buf); g["buffers"][0]["uri"]="mapa_i.bin"
open(d+"/mapa_i.bin","wb").write(buf); json.dump(g,open(d+"/mapa_i.gltf","w"))
print("ok", len(buf)//1000000, "MB")
