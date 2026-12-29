import colorsys, json, re
import numpy as np
from PIL import Image
J='/root/skillshop/src/main/java/com/skillshop/Weapon.java'; R='/root/skillshop/src/main/resources/assets/skillshop/'
rows=[re.findall(r'"([^"]+)"',l) for l in open(J) if l.startswith('        {"')]
AS=['Dawnfire','Moonfall','Prism','Aether','Discord','Eternity','Zenith','Cataclysm','Oblivion','Origin']
rows=[n+[f'{a} {k}' for a in AS] for n,k in zip(rows,['Bow','Waraxe','Dagger','Spear','Staff'])]
base=['bow_standby','iron_axe','iron_sword','iron_shovel','blaze_rod']
C=[('7a4f28','b98a52'),('a85f2c','e8a866'),('2f5fd8','a8e2ff'),('2f7d2a','a6ec4e'),('9c2c0c','ffa030'),('6e0b1a','ff5262'),('c98a08','fff27c'),('4a0fa0','d678ff'),
   ('6d7f92','ff8b3a'),('ff6a00','ffe95e'),('1b1028','9438f0'),('ffc81a','ff2b2b'),
   ('ff8a00','fff3a0'),('5a78e0','e8eeff'),('ff5ad0','7afcff'),('b8a0ff','ffffff'),('e01050','30101c'),('ff3030','40c8ff'),('00a0ff','ffffff'),('ff4a00','ffe000'),('05050a','ff30c0'),('00c878','ffe890')]
handle=['6b4a24']*4+['4a3020']*4+['3a3f4a','5a2a10','0e0a18','f2f2f2','5a2a10','28305a','4a2a5a','d8d8f0','1a0a10','f2f2f2','203a5a','3a0a05','20102a','f8f0d0']
rgb=lambda h: np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
models=json.load(open(R+'models/item/winters_fang.json'))
sheet=Image.new('RGBA',(22*68,5*68),(40,40,48,255))
for r,names in enumerate(rows):
    im=np.array(Image.open(f'/tmp/van/{base[r]}.png').convert('RGBA')).astype(float)
    a=im[...,3]>0; mx,mn=im[...,:3].max(-1),im[...,:3].min(-1); sat=(mx-mn)/np.maximum(mx,1); lum=im[...,:3]@[.3,.59,.11]
    metal=a&(sat<.18) if r in(1,2,3) else a&(sat>.18)
    if r==0: string=a&~metal
    Y,X=np.mgrid[:16,:16]; g=(X+15-Y)/30
    if r==0: g=np.abs(g-g[metal].mean()); 
    g=(g-g[metal].min())/max(1e-6,np.ptp(g[metal]))
    L=(lum-lum[metal].min())/max(1,np.ptp(lum[metal]))
    for t,n in enumerate(names):
        o=im.copy(); c=rgb(C[t][0])[None,None]*(1-g[...,None])+rgb(C[t][1])[None,None]*g[...,None]
        shade=.42+.75*L
        v=c*shade[...,None]+np.clip(L-.8,0,1)[...,None]*200
        o[...,:3]=np.where(metal[...,None],v,o[...,:3])
        rest=a&~metal
        if r in(1,2,3):
            k=(lum/np.maximum(lum[rest].max(),1))[...,None]; o[...,:3]=np.where(rest[...,None],rgb(handle[t])*(.45+.75*k),o[...,:3])
        elif r==0 and t>=6: o[...,:3]=np.where(rest[...,None],rgb(C[t][1])*.4+150,o[...,:3])
        slug=n.lower().replace("'",'').replace(' ','_')
        out=Image.fromarray(o.clip(0,255).astype(np.uint8)); out.save(R+f'textures/items/{slug}.png')
        m=json.loads(json.dumps(models)); m['textures']['layer0']=f'skillshop:items/{slug}'
        if r==0: m['display']['thirdperson']={'rotation':[5,80,-45],'translation':[.75,0,.25],'scale':[1,1,1]}
        json.dump(m,open(R+f'models/item/{slug}.json','w'),indent=4)
        b=out.resize((64,64),0); sheet.paste(b,(t*68+2,r*68+2),b)
sheet.save('/tmp/weapons.png'); print(sum(map(len,rows)))
