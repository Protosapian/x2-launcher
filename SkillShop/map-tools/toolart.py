import json, re
import numpy as np
from PIL import Image
exec(open('weapons.py').read().split('models=')[0])
kinds=re.findall(r'(HAMMER|MULTITOOL|PICKAXE|DRILL)\("([^"]+)"[^\n]*\n\s+("[^\n]+?)\)[,;]',open(J.replace('Weapon','Tool')).read())
rows=[re.findall(r'"([^"]+)"',k[2]) for k in kinds]+[[f'{a} {k[1]}' for a in AS] for k in kinds]
G=[('Leaping Feather','feather','8fd8ff','ffffff'),('Night Eye','ender_eye','2a1a6a','8f7bff'),('Grappling Hook','fishing_rod_uncast','7a3f18','ffb35a'),('Recall Compass','compass','1f8f8a','9dfff0'),
('Miners Clock','clock','b0521a','ffd27a'),('Windtear','ghast_tear','4fd0b0','eafff8'),('Blink Pearl','ender_pearl','a01890','ff9cf4'),('Mending Star','nether_star','d02a50','ffc0cc'),
('Fury Powder','blaze_powder','b01818','ff9a6a'),('Ward Shard','prismarine_shard','2a62c0','c4e4ff'),('Frost Orb','snowball','4aa8e8','f0fbff'),('Merchants Coin','gold_nugget','c07a10','fff08a')]
AC=C[12:]
AC0=[('ff8a00','fff3a0'),('5a78e0','e8eeff'),('ff5ad0','7afcff'),('b8a0ff','ffffff'),('e01050','30101c'),('ff3030','40c8ff')]
model=json.load(open(R+'models/item/winters_fang.json'))
sheet=Image.new('RGBA',(18*68,9*68),(40,40,48,255))
def make(name,src,c0,c1,hand,r,t):
    im=np.array(Image.open(f'/tmp/van/{src}.png').convert('RGBA').crop((0,0,16,16))).astype(float)
    a=im[...,3]>0; lum=im[...,:3]@[.3,.59,.11]; sat=(im[...,:3].max(-1)-im[...,:3].min(-1))/np.maximum(im[...,:3].max(-1),1)
    metal=a&(sat<.18) if hand else a
    Y,X=np.mgrid[:16,:16]; g=(X+15-Y)/30; L=(lum-lum[metal].min())/max(1,np.ptp(lum[metal]))
    if not hand: g=L
    c=rgb(c0)*(1-g[...,None])+rgb(c1)*g[...,None]
    o=im.copy(); o[...,:3]=np.where(metal[...,None],c*(.42+.75*L)[...,None]+np.clip(L-.8,0,1)[...,None]*200,o[...,:3])
    rest=a&~metal
    if hand and rest.any(): o[...,:3]=np.where(rest[...,None],rgb(hand)*(.45+.75*lum/max(1,lum[rest].max()))[...,None],o[...,:3])
    slug=name.lower().replace("'",'').replace(' ','_'); out=Image.fromarray(o.clip(0,255).astype(np.uint8)); out.save(R+f'textures/items/{slug}.png')
    m=json.loads(json.dumps(model)); m['textures']['layer0']=f'skillshop:items/{slug}'
    if not hand and src!='fishing_rod_uncast': m['display']['thirdperson']={'rotation':[-90,0,0],'translation':[0,1,-3],'scale':[.55]*3}
    json.dump(m,open(R+f'models/item/{slug}.json','w'),indent=4)
    b=out.resize((64,64),0); sheet.paste(b,(t*68+2,r*68+2),b)
RC=[('ffffff','7dffb0'),('2aa08a','c8fff0'),('7a30c0','ffc0ff'),('ff9a00','fff6b0'),('8a9ae0','f4f8ff'),('20c0d8','e8ffff')]
RH=['c8a060','20403a','301848','6a3208','28305a','e0f8ff']; AH=handle[12:]
drill=np.array(Image.open(R+'textures/items/titan_drill.png').convert('RGBA')).astype(float); dm=json.load(open(R+'models/item/titan_drill.json'))
# The drill art points up and left. That already aims at the crosshair in first person, but third person needs a quarter turn.
dm['display']['firstperson']['rotation']=[0,-135,25]; dm['display']['thirdperson']['rotation']=[0,90,-125]
def makedrill(name,c0,c1,row,t):
    a=drill[...,3]>0; lum=drill[...,:3]@[.3,.59,.11]; L=np.clip((lum-lum[a].min())/np.ptp(lum[a]),0,1); n=drill.shape[0]
    X=np.mgrid[:n,:n][1]; g=((X+n-1-np.mgrid[:n,:n][0])/(2*n-2))[...,None]
    o=drill.copy(); c=rgb(c0)*(1-g)+rgb(c1)*g; o[...,:3]=np.where(a[...,None],c*(.35+.85*L)[...,None]+np.clip(L-.8,0,1)[...,None]*220,o[...,:3])
    slug=name.lower().replace(' ','_'); out=Image.fromarray(o.clip(0,255).astype(np.uint8)); out.save(R+f'textures/items/{slug}.png')
    m=json.loads(json.dumps(dm)); m['textures']['layer0']=f'skillshop:items/{slug}'; json.dump(m,open(R+f'models/item/{slug}.json','w'),indent=4)
    b=out.resize((64,64),0); sheet.paste(b,(t*68+2,row*68+2),b)
print(list(map(len,rows)))
for r in range(4):
    for t,n in enumerate(rows[r]):
        if r==3: makedrill(n,*C[t],3,t)
        else:
            k=t+6 if r==2 else t; c,h=(C[k],handle[k]) if k<12 else (RC[k-12],RH[k-12]); make(n,['iron_pickaxe','shears','iron_pickaxe'][r],*c,h,r,t)
    for t,n in enumerate(rows[4+r]):
        if r==3: makedrill(n,*AC[t],3,t+6)
        else: make(n,['iron_pickaxe','shears','iron_pickaxe'][r],*AC[t],AH[t],[4,5,8][r],t)
for t,(n,s,c0,c1) in enumerate(G): make(n,s,c0,c1,None,6,t)
GE=[('Amber','a84a00','ffc060'),('Topaz','b08a00','fff890'),('Amethyst','5a1a9a','e0a0ff'),('Jade','1a7a2a','a8ff90'),('Sapphire','1a50c0','a0d8ff'),('Ruby','900a1a','ff8080'),('Aquamarine','0a6a78','90fff0'),('Opal','a0a8c0','ffffff'),('Rose Quartz','b04a80','ffd0ec'),('Onyx','0a0a10','6a6a80'),('Zircon','8090a0','f0faff'),('Tanzanite','2a1ab0','8a9aff'),('Alexandrite','0a5a3a','c05090'),('Black Opal','101828','50e0c0'),('Painite','5a1408','ff9a50'),('Musgravite','8a1090','ffc8ff')]
for t,(n,c0,c1) in enumerate(GE): make(n,'emerald' if t%3==0 else 'diamond' if t%3==1 else 'quartz',c0,c1,None,7,t)
make('Proto Crystal','nether_star','6a20e0','8affff',None,8,16)
# The Drill of All Gems: pink tip, brown body, black base, with a few gems set into it.
a=drill[...,3]>0; n=drill.shape[0]; Y,X=np.mgrid[:n,:n]; lum=drill[...,:3]@[.3,.59,.11]; L=np.clip((lum-lum[a].min())/np.ptp(lum[a]),0,1)
f=X+Y; f=(f-f[a].min())/np.ptp(f[a]); band=np.where(f<.42,0,np.where(f<.72,1,2)); o=drill.copy()
o[...,:3]=np.where(a[...,None],np.array([rgb('ff6fb5'),rgb('8a5230'),rgb('2a2228')])[band]*(.6+.6*L)[...,None]+np.clip(L-.8,0,1)[...,None]*160,o[...,:3])
for i,(y,x) in enumerate(np.argwhere(a)[5::11]): o[y,x,:3]=rgb(['ffd0ec','ff9ad0','ffe9f6','ff4fa0'][i%4])
Image.fromarray(o.clip(0,255).astype(np.uint8)).save(R+'textures/items/drill_of_all_gems.png')
m=json.loads(json.dumps(dm)); m['textures']['layer0']='skillshop:items/drill_of_all_gems'; json.dump(m,open(R+'models/item/drill_of_all_gems.json','w'),indent=4)
sheet.save('/tmp/tools.png')
