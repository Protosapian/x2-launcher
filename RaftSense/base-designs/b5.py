from kit import *
def tower():
    b=Kit('Radio Lighthouse');W=(25,25);R=(24,24)
    b.deck([(i,j) for i in range(9) for j in range(9)],'3');b.nets([(i,9) for i in range(9)])
    # ground floor 5x5, second floor 5x5, 7x7 platform on top, lantern room on that
    b.room(2,6,2,6,0,{(4,2,'S'):'door',(3,2,'S'):'win',(5,2,'S'):'win',(2,5,'W'):'win',(6,4,'E'):'win',(4,6,'N'):'win'},m='3',col=W)
    for l in(0,2):
        for x in(1.5,6.5):
            for z in(1.5,6.5): b.pil(x,z,l,'3',col=R)
    h1=[(2,3),(2,4)];b.steps(2,3,'N',0,'3')
    b.pil(3.5,4.5,0,'3')
    b.floor(2,6,2,6,2,h1,m='3',auto=True,avoid={(1.5,3.5),(2.5,3.5),(2.5,4.5),(2.5,2.5)})
    b.room(2,6,2,6,2,{(3,2,'S'):'win',(5,2,'S'):'win',(2,4,'W'):'win',(6,3,'E'):'win',(6,5,'E'):'win',(4,6,'N'):'win'},m='3',col=R)
    for k in((2,3,'E'),(2,4,'E'),(2,3,'S')): b.w(*k,2,'fence','3')
    b.pil(4.5,3.5,2,'3')
    h2=[(6,4),(6,5)];b.steps(6,5,'S',2,'3')
    for x in(.5,3.5,5.5,7.5):
        for z in(.5,7.5): b.pil(x,z,0,'3',col=W);b.pil(x,z,2,'3',col=W)
    for z in(3.5,5.5):
        for x in(.5,7.5): b.pil(x,z,0,'3',col=W);b.pil(x,z,2,'3',col=W)
    b.floor(1,7,1,7,4,h2,m='3',auto=True,avoid={(6.5,4.5),(5.5,4.5),(5.5,5.5),(5.5,3.5)})
    for i in range(1,8): b.w(i,1,'S',4,'fence','3',col=R);b.w(i,7,'N',4,'fence','3',col=R)
    for j in range(1,8): b.w(1,j,'W',4,'fence','3',col=R);b.w(7,j,'E',4,'fence','3',col=R)
    b.w(6,4,'E',4,'fence','3',col=R);b.w(6,5,'E',4,'fence','3',col=R);b.w(6,5,'N',4,'fence','3',col=R)
    b.room(3,5,3,5,4,{(4,3,'S'):'door',(3,4,'W'):None},m='3',base='win',col=W)
    b.floor(3,5,3,5,6,m='3',auto=True);b.at('Block_Ladder_Tier3',2.5,4,90,4)
    b.room(3,5,3,5,6,{(3,4,'W'):None},m='3',base='fence',col=R)
    for x in(2.5,5.5):
        for z in(2.5,5.5): b.pil(x,z,4,'3',col=R)
    # radio
    b.at('Reciever',3.4,4.9,180,4) if 0 else b.at('Reciever',4.1,4.75,180,4)
    b.at('Reciever_Antenna',1.1,1.1,0,4);b.at('Reciever_Antenna',6.9,1.1,0,4);b.at('Reciever_Antenna',4,7.1,0,4)
    b.at('Lantern_FireBasket',4,4,0,6);b.at('Flag_01',3,3,0,6);b.at('Flag_03',5,5,0,6);b.at('Lantern_FireBasket',5,3,0,6);b.at('Lantern_FireBasket',3,5,0,6)
    b.at('BatteryCharger',3,4,90,4) if 0 else None
    b.at('Storage_Small',5.05,3.2,0,4);b.on('Lantern_Metal',4,5,'N',4,1.8) if 0 else None
    # keeper's rooms
    b.at('CookingStand_Food_Electric',5.9,2.35,0) ;b.at('Fridge',6.05,3.4,270);b.at('Table_Round',4.7,5.2,90);b.at('Chair_Wood',5.62,5.2,270);b.at('Storage_Large',3.2,6.1,180);b.at('Storage_Large',5.6,6.1,180);b.at('ResearchTable',2.75,5.6,0) if 0 else None
    b.on('Lantern_Metal',4,2,'S',0,2.1) if 0 else None;b.on('Lantern_Metal',5,6,'N',0,1.9) if 0 else None;b.on('Lantern_Metal',6,5,'E',0,1.6);b.on('Lantern_Metal',2,2,'S',0,1.6)
    b.on('Lantern_Metal',2,2,'S',0,1.6,inside=False);b.on('Lantern_Metal',6,2,'S',0,1.6,inside=False)
    b.at('Bed_Wood',3.05,5.92,0,2);b.at('Rug_Round_Large',4.2,4.2,0,2);b.at('Cupboard_Medium',4.6,2.05,0,2) if 0 else None;b.at('Shelf_Wood',4,2.05,0,2);b.at('WorldGlobe',4.6,6.1,0,2);b.at('Sofa',4.0,3.4,0,2);b.on('Lantern_Metal',6,6,'N',2,1.6);b.on('Lantern_Metal',2,2,'S',2,1.6)
    # deck
    b.at('SteeringWheel',4,8,0);b.at('CookingStand_Purifier_Two',1.3,7.9,90);b.at('Anchor_Throwable',8,0,0) if 0 else None;b.at('CookingStand_Smelter',7.4,8.05);b.at('Cropplot_Medium',.6,-.05);b.at('Cropplot_Medium',7.4,-.05);b.at('Cropplot_Large_Tier3',8,5) if 0 else None
    b.at('Lantern_FireBasket',2.6,.1);b.at('Lantern_FireBasket',5.4,.1);b.at('Sail',6,8.0,0) if 0 else None;b.at('Utopia_Plant_1',3.1,1.1);b.at('Utopia_Plant_1',4.9,1.1)
    return b
def radio(b):
    r=[k for k in b.b if k.n.endswith('Reciever')][0];a=[k for k in b.b if 'Antenna' in k.n]
    print('   radio base y %.2f, dist'%r.p[1],[round(float(np.linalg.norm(x.p-r.p)),1) for x in a],'dh',[round(float(abs(x.p[1]-r.p[1])),2) for x in a],'between',[round(float(np.linalg.norm(a[i].p-a[k].p)),1) for i in range(3) for k in range(i)])
if __name__=='__main__':
    b=tower();b.rep();pipes(b.b);radio(b)
    show(b,[((-9,12,-11),(6,3.6,6)),((21,14,20),(6,3.6,6)),((6,16,-3),(6,0,6.6),cut(2)),((6,18,-1),(6,2.4,6.4),cut(4,2)),((6,21,1),(6,4.8,6.6),cut(6,4)),((-3,8.5,-1),(6,6,6))],3,(720,480))
