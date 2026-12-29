import json,struct,sys,numpy as np
p=sys.argv[1]; d=bytearray(open(p,'rb').read()); jl=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+jl]); off=20+jl+8
i=[k for k,n in enumerate(j['nodes']) if n['name']=='bolt'][0]; n=j['nodes'][i]; print({k:v for k,v in n.items()})
for m in j['meshes'][n['mesh']]['primitives']:
    a=j['accessors'][m['attributes']['POSITION']]; bv=j['bufferViews'][a['bufferView']]; o=off+bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',12)
    v=np.array([struct.unpack_from('<3f',d,o+st*k) for k in range(a['count'])])
    print(a['count'],v.min(0),v.max(0)); r=v[:,2]>-.07; print('moved',r.sum())
    v[r,2]=-.07; v[r,1]=np.minimum(v[r,1],.035); v[r,0]*=.8
    for k in range(a['count']): struct.pack_into('<3f',d,o+st*k,*v[k])
    f=v.astype('f4'); a['min']=[float(x) for x in f.min(0)]; a['max']=[float(x) for x in f.max(0)]
s=json.dumps(j,separators=(',',':')).encode(); s+=b' '*(-len(s)%4)
b=d[20+jl:]; o=b'glTF'+struct.pack('<II',2,20+len(s)+len(b))+struct.pack('<I',len(s))+b'JSON'+s+bytes(b); open(sys.argv[2],'wb').write(o)
