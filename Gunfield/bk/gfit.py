from pfit import *
GR={'m4':(-.19,'base'),'akm':(-.245,'base'),'m870':(-.42,'pump')}
g=sys.argv[1]; z,part=GR[g]; P=f'out/{g}.glb'
s=surf(P,[part],(z-.05,z+.05)); lo=s[:,1].min(); rx=np.percentile(s[:,0],99); lx=s[:,0].min(); mid=lo+(.024 if g!='m4' else .03); print(g,'lo',lo.round(3),'hi',s[:,1].max().round(3),'x',lx.round(3),rx.round(3))
o=pfit(P,(0,lo,z),(0,0,-1),only=(part,),hc=(0,0,z),sl=.05,xr=.06,Y=(0,1.,0),mc=(rx*.75,lo-.0155),rot0=(.62,.2,-.76),th=(lx-.0085,mid+.012,z-.03))
pickle.dump(o,open(f'out/{g}.grip','wb'))
