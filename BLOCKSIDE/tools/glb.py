import json, struct, numpy as np
class Buf:
    def __init__(s): s.b = bytearray(); s.v = []; s.a = []
    def add(s, arr, typ, tgt=None, mm=False, norm=False):
        ct = {np.dtype('float32'): 5126, np.dtype('uint32'): 5125, np.dtype('uint16'): 5123, np.dtype('uint8'): 5121}[arr.dtype]
        while len(s.b) % 4: s.b.append(0)
        s.v.append(dict(buffer=0, byteOffset=len(s.b), byteLength=arr.nbytes, **({'target': tgt} if tgt else {}))); s.b += arr.tobytes()
        a = dict(bufferView=len(s.v)-1, componentType=ct, count=len(arr), type=typ)
        if norm: a['normalized'] = True
        if mm: a['min'] = np.atleast_1d(arr.min(0)).tolist(); a['max'] = np.atleast_1d(arr.max(0)).tolist()
        s.a.append(a); return len(s.a)-1
def save(path, doc, buf):
    doc.update(asset={'version': '2.0'}, buffers=[{'byteLength': len(buf.b)}], bufferViews=buf.v, accessors=buf.a, scene=0)
    j = json.dumps(doc, separators=(',', ':')).encode(); j += b' '*(-len(j) % 4); b = bytes(buf.b)+b'\0'*(-len(buf.b) % 4)
    open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(j)+len(b))+struct.pack('<II', len(j), 0x4E4F534A)+j+struct.pack('<II', len(b), 0x004E4942)+b)
def skeleton_nodes(J, PAR, NAMES, off=0):
    n = []
    for i, k in enumerate(NAMES):
        t = J[i]-(J[PAR[i]] if PAR[i] >= 0 else 0)
        d = dict(name=k, translation=[float(x) for x in t]); c = [off+j for j, p in enumerate(PAR) if p == i]
        if c: d['children'] = c
        n.append(d)
    return n
def write_glb(path, P, N, T, I, W, J, PAR, NAMES, X=None):
    b = Buf(); idx = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, idx, 1); w = w/np.maximum(w.sum(1, keepdims=True), 1e-6)
    N = N/np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6)
    at = dict(POSITION=b.add(P.astype('float32'), 'VEC3', 34962, True), NORMAL=b.add(N.astype('float32'), 'VEC3', 34962), TEXCOORD_0=b.add(T.astype('float32'), 'VEC2', 34962),
              JOINTS_0=b.add(idx.astype('uint16'), 'VEC4', 34962), WEIGHTS_0=b.add(w.astype('float32'), 'VEC4', 34962))
    at['COLOR_0'] = b.add((np.c_[(P[:, :1]+1)/2, P[:, 1:2]/2, P[:, 2:]+.5, np.ones(len(P))].clip(0, 1)*65535+.5).astype('uint16'), 'VEC4', 34962, norm=True)
    if X is not None: at['TEXCOORD_1'] = b.add(X.astype('float32'), 'VEC2', 34962)
    ii = b.add(I.astype('uint32').ravel(), 'SCALAR', 34963)
    ib = np.tile(np.eye(4, dtype='float32'), (len(J), 1, 1)); ib[:, 3, :3] = -J
    m = b.add(ib.reshape(-1, 16), 'MAT4'); n = skeleton_nodes(J, PAR, NAMES, 1)
    doc = dict(meshes=[dict(name='Body', primitives=[dict(attributes=at, indices=ii, material=0)])], materials=[dict(name='person', doubleSided=True)],
        nodes=[dict(name='Body', mesh=0, skin=0)]+n, skins=[dict(joints=list(range(1, len(n)+1)), inverseBindMatrices=m, skeleton=1)], scenes=[dict(nodes=[0, 1])])
    save(path, doc, b)
