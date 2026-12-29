from PIL import Image
import numpy as np,os
from scipy import ndimage as nd
O=os.path.expanduser('~/gf/a/env/')
def bleed(im):
    a=np.asarray(im).astype(np.float32); m=a[...,3]>215; i=nd.distance_transform_edt(~m,return_distances=False,return_indices=True); a[...,:3]=a[i[0],i[1],:3]; return Image.fromarray(a.astype(np.uint8))
V=os.path.expanduser('~/bk/v/')
g=Image.new('RGBA',(2048,1024))
for k in range(4): g.paste(bleed(Image.open(V+f'g{k}.png')),((k%2)*1024,(k//2)*512))
g.save(O+'grass.png')
a=np.asarray(g).astype(float); print('mean',[(a[(k//2)*512:(k//2)*512+512,(k%2)*1024:(k%2)*1024+1024][a[(k//2)*512:(k//2)*512+512,(k%2)*1024:(k%2)*1024+1024][...,3]>128].mean(0)).round() for k in range(4)])
t=Image.new('RGBA',(1024,1024))
for k,(f,c) in enumerate((('d45218',(.62,.72,.62)),('dc3fbd',(.8,.85,.75)))):
    im=Image.open(V+f't_{f}.png'); s=1024/im.height; im=im.resize((int(im.width*s),1024),Image.LANCZOS); im=im.crop(((im.width-512)//2,0,(im.width-512)//2+512,1024)); b=np.asarray(bleed(im)).astype(np.float32); l=b[...,:3].mean(-1,keepdims=True); b[...,:3]=(l+(b[...,:3]-l)*.72)*np.array(c); print(f,Image.open(V+f't_{f}.png').size); t.paste(Image.fromarray(b.astype(np.uint8)),(k*512,0))
t.save(O+'trees.png')
for f in ['leafy_grass','grass_path_2','withered_grass']:
    print(f,np.asarray(Image.open(os.path.expanduser(f'~/gf/a/tex/{f}_Diffuse.jpg'))).mean((0,1)).round())
