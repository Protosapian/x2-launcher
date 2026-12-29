import json,glob,fnmatch,os,math,sys
D='/root/mcdata/data/minecraft/'
strip=lambda s:s.replace('minecraft:','')
items=sorted(os.path.basename(p)[:-5] for p in glob.glob('/root/mcdata/assets/minecraft/items/*.json'))
base=[l.strip().split('=') for l in open('base.txt') if '=' in l and l[0]!='#']
NEVER=set('air barrier bedrock light command_block repeating_command_block chain_command_block command_block_minecart structure_block structure_void jigsaw debug_stick knowledge_book end_portal_frame reinforced_deepslate test_block test_instance_block spawner trial_spawner vault petrified_oak_slab player_head budding_amethyst'.split())
price={}
for i in items:
    if i in NEVER or i.endswith('_spawn_egg') or i.startswith('infested_'): continue
    for g,p in base:
        if fnmatch.fnmatchcase(i,g): price[i]=float(p);break
explicit=dict(price)
def tag(t):
    r=[]
    for v in json.load(open(D+'tags/item/'+strip(t)+'.json'))['values']:
        v=v if isinstance(v,str) else v['id']
        r+= tag(v[1:]) if v[0]=='#' else [strip(v)]
    return r
def ing(x):
    if isinstance(x,dict): x=x.get('item') or '#'+x['tag']
    if isinstance(x,list): return [j for y in x for j in ing(y)]
    return tag(x[1:]) if x[0]=='#' else [strip(x)]
REM={'milk_bucket':'bucket','water_bucket':'bucket','lava_bucket':'bucket','honey_bottle':'glass_bottle'}
R=[]
for f in glob.glob(D+'recipe/*.json'):
    r=json.load(open(f));t=strip(r['type']);res=r.get('result')
    if not res: continue
    n=1 if isinstance(res,str) else res.get('count',1)
    out=strip(res if isinstance(res,str) else res['id'])
    if t=='crafting_shaped': I=[ing(r['key'][c]) for row in r['pattern'] for c in row if c!=' ']
    elif t=='crafting_shapeless': I=[ing(x) for x in r['ingredients']]
    elif t in('smelting','blasting','smoking','campfire_cooking','stonecutting'): I=[ing(r['ingredient'])]
    elif t=='crafting_transmute': I=[ing(r['input']),ing(r['material'])]
    elif t=='smithing_transform': I=[ing(r[k]) for k in('template','base','addition') if k in r]
    else: continue
    R.append((out,n,I))
for i in items:
    if i.endswith('_concrete'): R.append((i,1,[[i+'_powder']]))
    for a in('exposed_','weathered_','oxidized_'):
        if i.startswith(a): b=i[len(a):]; R.append((i,1,[[b if b in items else 'copper_block']]))
def relax(P,fixed):
    ch=True
    while ch:
        ch=False
        for out,n,I in R:
            if out in fixed or out in NEVER: continue
            c=0
            for alts in I:
                v=[P[a]-price.get(REM.get(a),0) for a in alts if a in P]
                if not v: c=None;break
                c+=min(v)
            if c is None: continue
            c/=n
            if c<P.get(out,1e18)-1e-9: P[out]=c;ch=True
for i in list(price):
    if i.endswith('_concrete'): del price[i];del explicit[i]
relax(price,explicit)
price={k:max(.01,math.floor(v*100+1e-6)/100) for k,v in price.items()}
missing=[i for i in items if i not in price and i not in NEVER and not i.endswith('_spawn_egg') and not i.startswith('infested_')]
print('unpriced:',missing)

shop=json.load(open('shop.json')) if os.path.exists('shop.json') else []
buy={}
def nice(x):
    if x<20: return math.ceil(x)
    m=10**(math.floor(math.log10(x))-1); return math.ceil(x/m)*m
for c in shop:
    out=[]
    for e in c['items']:
        n,_,p=e.partition('=')
        assert n in items,n
        assert n in price,n
        buy[n]=int(p) if p else nice(price[n]*3)
        assert buy[n]>=price[n]*2,(n,buy[n],price[n])
        out.append(n)
    c['items']=out
cost={k:float(v) for k,v in buy.items()}
relax(cost,{})
bad=[(i,round(cost[i],2),price[i]) for i in price if i in cost and price[i]>cost[i]]
print('free money loops:',bad)
if not missing and not bad:
    o='../src/main/resources/x2/'
    os.makedirs(o,exist_ok=True)
    json.dump({'sell':dict(sorted(price.items())),'buy':buy},open(o+'prices.json','w'),indent=0)
    json.dump(shop,open(o+'shop.json','w'),indent=1)
    print(len(price),'sell',len(buy),'buy')
if len(sys.argv)>1: print({k:(price.get(k),buy.get(k)) for k in sys.argv[1:]})
