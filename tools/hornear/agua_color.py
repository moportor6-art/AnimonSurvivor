import sys,numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
d=sys.argv[1].rstrip('/')+'/'; ref=np.array([157,189,204])
s=Image.open(d+'suelo.jpg').convert('RGB'); c=Image.open(d+'colision.png')
a=np.asarray(s.resize(c.size,Image.BOX)).astype(int)
agua=(abs(a-ref)<14).all(axis=2); cc=np.asarray(c).copy()
print('agua %.1f %% ; caminable antes %.1f'%(100*agua.mean(),100*(cc>127).mean())); cc[agua]=0; print('después %.1f'%(100*(cc>127).mean()))
Image.fromarray(cc,'L').save(d+'colision.png')
