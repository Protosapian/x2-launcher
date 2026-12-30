from kit import *
def ship():
    b=Kit('The Flagship');R=(23,23);D=(26,26);W=(25,25);T='Block_Foundation_Triangular_Wood'
    hole=(3,15)
    cells=[(i,j) for i in range(7) for j in range(16) if (i,j)!=hole]+[(i,16) for i in range(1,6)]+[(i,17) for i in range(2,5)]+[(3,18)]
    b.deck(cells)
    for i,j,y in((6,16,0),(0,16,270),(5,17,0),(1,17,270),(4,18,0),(2,18,270)): b.put(T,i*S,0,j*S,y,1)
    b.nets([(-1,j) for j in range(11,16)]+[(7,j) for j in range(11,16)])
    for i,j,y in((6,16,45),(5,17,45),(4,18,45),(0,16,315),(1,17,315),(2,18,315)): b.put('Block_Wall_Fence_Plank',i*S,0,j*S,y,5,col=R)
    b.w(3,18,'N',0,'fence',col=R)
    for j in list(range(11,16)): b.w(0,j,'W',0,'fence',col=R);b.w(6,j,'E',0,'fence',col=R)
    # stern castle
    b.room(1,5,1,5,0,{(3,5,'N'):'door',(2,5,'N'):'win',(4,5,'N'):'win',(1,3,'W'):'win',(5,3,'E'):'win',(2,1,'S'):'win',(4,1,'S'):'win'},col=R)
    for x in(.5,5.5):
        for z in(.5,5.5): b.pil(x,z,0,col=D)
    for x in(-.5,6.5): b.pil(x,-.5,0,col=D);b.pil(x,2.5,0,col=D);b.pil(x,5.5,0,col=D)
    for x in(1.5,4.5): b.pil(x,-.5,0,col=D)
    b.floor(0,6,0,5,2,auto=True)
    b.steps(1,7,'S',0);b.steps(5,7,'S',0)
    for i in range(7): b.w(i,0,'S',2,'fence',col=R)
    for j in range(6): b.w(0,j,'W',2,'fence',col=R);b.w(6,j,'E',2,'fence',col=R)
    for i in(0,2,3,4,6): b.w(i,5,'N',2,'fence',col=R)
    # captain's cabin
    b.room(2,4,1,3,2,{(3,3,'N'):'door',(2,3,'N'):'win',(4,3,'N'):'win',(2,2,'W'):'win',(4,2,'E'):'win',(3,1,'S'):'win'},col=W)
    for x in(1.5,4.5):
        for z in(.5,3.5): b.pil(x,z,2,col=D)
    b.hip(2,4,1,3,4,col=D)
    b.at('SteeringWheel',3,5,0,2);b.at('EngineControls',4.2,4.9,0,2);b.at('Flag_02',.1,.1,0,2);b.at('Flag_02',5.9,.1,0,2);b.at('Lantern_FireBasket',.1,4.8,0,2);b.at('Lantern_FireBasket',5.9,4.8,0,2);b.at('HonkHorn_1',2.2,5.0,0,2)
    b.at('Bed_Wood',3.0,1.15,0,2);b.at('Rug_Round_Small',3,2.4,0,2);b.at('Storage_Small',4.1,2.9,180,2);b.at('WorldGlobe',2.0,2.9,0,2);b.on('Lantern_Metal',2,1,'S',2,1.5);b.on('Lantern_Metal',4,1,'S',2,1.5);b.on('Lantern_Metal',2,3,'N',2,1.5,inside=False) if 0 else None
    # crew deck
    b.at('Fridge',1.05,1.05);b.at('CookingPot',5.1,1.5);b.at('Juicer',5.05,3.1);b.at('Table_Round',3,3.0,90);b.at('Chair_Wood',2.0,3,90);b.at('Chair_Wood',4.0,3,270);b.at('Bed_Hammock',2.62,1.05);b.at('Storage_Large',1.0,4.9,90);b.at('Storage_Large',1.0,3.9,90);b.at('ResearchTable',5.05,4.7,0)
    b.on('Lantern_Metal',3,1,'S',0,1.7);b.on('Lantern_Metal',3,1,'S',0,1.7,dx=0) if 0 else None;b.on('Lantern_Metal',5,5,'N',0,1.9) if 0 else None
    b.on('Lantern_Metal',5,5,'N',0,1.9,inside=False) if 0 else None
    # engines amidships
    b.at('MotorWheel',0,8,0);b.at('MotorWheel',6,10,180)
    b.at('FuelTank',3,7);b.at('BiofuelExtractor_Advanced',4,9,180);b.at('BatteryCharger',2,9,90) if 0 else None
    # main deck
    b.at('Sail',3,12.2,0);b.at('Anchor_Stationary',*hole,0)
    b.at('Cropplot_Medium',1.0,11.1,90);b.at('Cropplot_Medium',1.0,12.7,90);b.at('Cropplot_Medium',5.0,11.1,90);b.at('Cropplot_Medium',5.0,12.7,90)
    b.at('CookingStand_Food_Two',.6,14.6);b.at('CookingStand_Purifier_Two',5.4,14.5);b.at('CookingStand_Smelter',1.2,10.0) if 0 else None
    b.at('Lantern_FireBasket',3,18.0);b.at('Chair_Wood',2.4,17,0);b.at('Chair_Wood',3.6,17,0);b.at('BirdsNest',0,7) ;b.at('Storage_Medium',6.0,6.6,270)
    b.pipe('Fuel',[(i,8) for i in range(1,6)]+[(5,9),(5,10)])
    return b
if __name__=='__main__':
    b=ship();b.rep();pipes(b.b)
    show(b,[((-13,10,-8),(4.5,2,12)),((17,10,34),(4.5,1,13)),((4.5,27,-2),(4.5,0,13),cut(2)),((4.5,14,-4),(4.5,2.4,4.5),cut(4,2))])
