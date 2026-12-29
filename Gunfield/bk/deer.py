import sys,json;sys.path.insert(0,'/root/bk')
from gl import *
s=G('~/obj/06598a.glb'); b=bytearray(s.b); mats={m['name']:i for i,m in enumerate(s.j['materials'])}
sm=lambda a,c,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(c-a),0,1))
mix=lambda A,B,t:A*(1-t[:,None])+np.array(B)*t[:,None]
rng=np.random.default_rng(4)
for k in s.N:
    if 'mesh' not in k: continue
    pr=s.j['meshes'][k['mesh']]['primitives']; mn=s.j['materials'][pr[0]['material']]['name']
    if 'kouqiang' in mn or 'initial' in mn: del k['mesh']; k.pop('skin',None); continue
    for p in pr:
        v=s.acc(p['attributes']['POSITION']).astype(float); n=s.acc(p['attributes']['NORMAL']).astype(float); x,y,z=v.T; N=len(v)
        if 'skin' not in k: c=np.tile([.02,.012,.008],(N,1))
        elif 'jiao' in mn:
            hd=np.abs(x)<.12; base=np.array([0,y[hd].min(),np.median(z[hd])]); a=s.j['accessors'][p['attributes']['POSITION']]; bv=s.j['bufferViews'][a['bufferView']]; st=bv.get('byteStride',12); o0=bv.get('byteOffset',0)+a.get('byteOffset',0)
            q=((v-base)*[.5,.62,.6]+base).astype('<f4')
            for i in range(N): b[o0+i*st:o0+i*st+12]=q[i].tobytes()
            a['min']=q.min(0).tolist(); a['max']=q.max(0).tolist()
            r=np.abs(x); c=mix(np.tile([.17,.115,.07],(N,1)),[.42,.34,.24],sm(.75,1.5,r+(y-2.6)*.35))
        else:
            c=np.tile([.23,.145,.085],(N,1)); c=mix(c,[.165,.092,.05],sm(1.62,1.8,y)*(z<.8)*sm(.3,.9,n[:,1])*.7)
            c=mix(c,[.40,.31,.21],sm(-.25,-.75,n[:,1])*sm(.95,1.1,y)*(1-sm(1.35,1.6,y))*(z<.9))
            c=mix(c,[.135,.088,.055],(1-sm(.75,1.05,y))*.85); c=mix(c,[.34,.25,.16],(1-sm(.8,1.15,y))*sm(.3,.8,-np.sign(x)*n[:,0])*.6)
            c=mix(c,[.52,.42,.29],sm(-.84,-.93,z)*sm(1.12,1.25,y)*(1-sm(1.68,1.8,y)))
            c=mix(c,[.19,.125,.08],sm(.85,1.1,z)*sm(1.5,1.7,y)*(1-sm(2.25,2.4,y))*(1-sm(1.35,1.5,z))*.75)
            c=mix(c,[.42,.34,.25],sm(1.4,1.6,z)*sm(-.2,-.7,n[:,1])*.8); c=mix(c,[.12,.08,.055],sm(1.6,1.78,z)*.7); c=mix(c,[.018,.015,.014],sm(1.84,1.9,z))
            c=mix(c,[.014,.012,.011],1-sm(.06,.11,y))
        c=c*rng.normal(1,.05,(N,1)); u=np.c_[np.clip(c,0,1),np.ones(N)].astype('<f4').tobytes()
        while len(b)%4: b.append(0)
        s.j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=len(u))); b+=u
        s.j['accessors'].append(dict(bufferView=len(s.j['bufferViews'])-1,componentType=5126,count=N,type='VEC4')); p['attributes']['COLOR_0']=len(s.j['accessors'])-1
for m in s.j['materials']: m.clear(); m.update(name='coat',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.9))
s.j.pop('textures',None);s.j.pop('images',None);s.j.pop('samplers',None)
s.j['buffers'][0]['byteLength']=len(b); J=json.dumps(s.j).encode(); J+=b' '*(-len(J)%4); b+=bytes(-len(b)%4)
open('/root/gf/a/animals/deer.glb','wb').write(b'glTF'+(2).to_bytes(4,'little')+(28+len(J)+len(b)).to_bytes(4,'little')+len(J).to_bytes(4,'little')+b'JSON'+J+len(b).to_bytes(4,'little')+b'BIN\0'+bytes(b))
