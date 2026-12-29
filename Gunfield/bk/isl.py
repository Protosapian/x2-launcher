from gl import *; from srcgun import verts,side; import sys
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
def isl(v,f):
    _,w=np.unique(v.round(5),axis=0,return_inverse=True); w=w.ravel(); F=w[f]; n=w.max()+1
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]]]); _,l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),directed=False)
    return l[F[:,0]]
if __name__=='__main__':
    a=verts(G('~/obj/9bb8f1.glb')); n,m,v,f=[p for p in a if 'Body' in p[0]][0]; l=isl(v,f); P=[]
    for k in range(l.max()+1):
        ff=f[l==k]; q=v[ff.ravel()]; lo,hi=q.min(0),q.max(0)
        if lo[0]>-16.9 and hi[0]<-15.95: P.append((str(k),'',v,ff)); print(k,len(ff),lo.round(3),hi.round(3))
    side([(p[0],'',p[2][p[3].ravel()],np.arange(len(p[3])*3).reshape(-1,3)) for p in P],(0,1,1),'m4b.png',H=1000)
    a=verts(G('~/obj/384565.glb'));
    for p in a[35:]: print(p[0][:32],p[2].min(0).round(2),p[2].max(0).round(2))
    g=G('~/obj/0d7a34.glb'); a=verts(g); side([p for p in a if p[0]!='Object_9'],(2,1,1),'gl.png',H=1300); print([(p[0],p[2].min(0).round(3),p[2].max(0).round(3)) for p in a])
    g=G('~/obj/e68ef6.glb'); a=verts(g); side([p for p in a if p[0] in('Object_92','Object_94')],(2,1,1),'rem.png')
    a=verts(G('~/obj/6db0ad.glb')); n,m,v,f=a[0]; l=isl(v,f); side([(str(k),'',v[f[l==k].ravel()],np.arange((l==k).sum()*3).reshape(-1,3)) for k in range(l.max()+1)],(0,1,1),'870.png'); print(l.max(), v.min(0),v.max(0))
    for k in range(l.max()+1): q=v[f[l==k].ravel()]; print(k,(l==k).sum(),q.min(0).round(3),q.max(0).round(3))
