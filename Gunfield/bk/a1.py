from gl import *
for p in ['8416c3','0d7a34','9c0503','a0e1e5','e68ef6']:
    g=G(f'~/obj/{p}.glb'); print('=====',p)
    G0=g.glob(np.array([0.]),None if not g.j.get('animations') else 0); R=g.rest()
    for sk in g.j['skins']:
        for jn in sk['joints'][:60]:
            n=g.N[jn]['name']
            if p=='8416c3' or any(k in n for k in('ARMA','CARG','CAMA','GAT','PAL','BAL','PUER','COS','SEG','BOT','CASQ','Body','Slide','Load','Trig','Rif','Pmag','Cam','Hand_','LeftHand_','LeftHandIndex','LeftArm','LeftFore')): print(n,'<-',g.N[g.par[jn]].get('name'),'bind',R[jn][:3,3].round(2),'t0',G0[jn][0,:3,3].round(3),'sc',np.linalg.norm(G0[jn][0,:3,:3],axis=0).round(3)[0])
    for i,k in enumerate(g.N):
        if 'mesh' in k: 
            m=g.j['meshes'][k['mesh']]['primitives'][0]; v=g.acc(m['attributes']['POSITION']); print('MESH',k['name'],len(v),v.min(0).round(2),v.max(0).round(2),'skin',k.get('skin'),'nodeT',G0[i][0,:3,3].round(3))
