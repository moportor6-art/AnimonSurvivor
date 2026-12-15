import UnityPy, json, base64, struct, sys, collections
AA="/home/claude/game/LumenTale Memories of Trey/LumenTale Memories of Trey_Data/StreamingAssets/aa/"
c=json.load(open(AA+"catalog.json"))
kd=base64.b64decode(c['m_KeyDataString']); ed=base64.b64decode(c['m_EntryDataString'])
nk=struct.unpack_from('<i',kd,0)[0]; keys=[]; o=4
for i in range(nk):
    t=kd[o]
    if t in (0,1):
        n=struct.unpack_from('<i',kd,o+1)[0]; raw=kd[o+5:o+5+n]; keys.append(raw.decode('ascii' if t==0 else 'utf-16le','replace')); o+=5+n
    elif t==2: keys.append(struct.unpack_from('<H',kd,o+1)[0]); o+=3
    else: keys.append(struct.unpack_from('<i',kd,o+1)[0]); o+=5
ne=struct.unpack_from('<i',ed,0)[0]
entries=[struct.unpack_from('<7i',ed,4+i*28) for i in range(ne)]
bd=base64.b64decode(c['m_BucketDataString']); nb=struct.unpack_from('<i',bd,0)[0]; o=4; m={}
for i in range(nb):
    koff,cnt=struct.unpack_from('<ii',bd,o); o+=8
    m[i]=struct.unpack_from('<%di'%cnt,bd,o); o+=4*cnt
ids=c['m_InternalIds']
def bundles(pref):
    for e in entries:
        pk=keys[e[5]]
        if isinstance(pk,str) and pk.endswith(pref):
            return [AA+"StandaloneWindows64/"+ids[entries[x][0]].split('\\')[-1] for x in m.get(e[2],[])]
if __name__=="__main__":
    bs=bundles(sys.argv[1]); print(len(bs))
    env=UnityPy.load(*bs)
    cnt=collections.Counter(o.type.name for o in env.objects); print(cnt.most_common(25))
