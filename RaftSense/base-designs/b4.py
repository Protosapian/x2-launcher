from kit import *
def works():
    b=Kit('Engine Works');O=(38,38);D=(39,39);Lg=(40,40)
    b.deck([(i,j) for i in range(13) for j in range(12)],'3');b.nets([(i,12) for i in range(13)])
    for j in(0,4): b.at('MotorWheel',0,j,0);b.at('MotorWheel',12,j+2,180)
    # hall
    b.room(3,9,6,10,0,{(6,6,'S'):'door',(4,6,'S'):'win',(8,6,'S'):'win',(9,8,'E'):'win',(3,8,'W'):'win',(5,10,'N'):'win',(7,10,'N'):'win',(6,10,'N'):'door'},m='3',col=Lg)
    for x in(2.5,9.5):
        for z in(5.5,10.5): b.pil(x,z,0,'3',col=O)
    hole=[(3,7),(3,8)];b.steps(3,7,'N',0,'3')
    b.pil(4.5,8.5,0,'3')
    b.floor(3,9,6,10,2,hole,m='3',auto=True,avoid={(2.5,7.5),(3.5,7.5),(3.5,8.5),(3.5,6.5)})
    # control room on the roof
    b.room(6,8,7,9,2,{(6,8,'W'):'door',(6,9,'W'):None,(7,7,'S'):'win',(6,7,'S'):'win',(8,7,'S'):'win',(8,8,'E'):'win',(7,9,'N'):'win'},m='3',col=O)
    b.floor(6,8,7,9,4,m='3',auto=True)
    b.at('Block_Ladder_Tier3',5.5,9,90,2)
    for i in range(3,10): b.w(i,6,'S',2,'fence','3',col=D);b.w(i,10,'N',2,'fence','3',col=D)
    for j in range(6,11): b.w(3,j,'W',2,'fence','3',col=D);b.w(9,j,'E',2,'fence','3',col=D)
    b.w(3,8,'E',2,'fence','3',col=D);b.w(3,7,'E',2,'fence','3',col=D);b.w(3,7,'S',2,'fence','3',col=D)
    b.at('WindTurbine',7,8,180,4)
    for k in((6,7,'S'),(7,7,'S'),(8,7,'S'),(6,9,'N'),(7,9,'N'),(8,9,'N')): b.w(*k,4,'fence','3',col=D)
    b.at('SteeringWheel',7,8,0,2);b.at('EngineControls',7.9,8.3,0,2);b.at('Radio',6.2,8.95,180,2);b.on('Lantern_Metal',8,9,'N',2,1.5)
    # hall gear
    b.at('CookingStand_Smelter_Electric',8.5,9.75,0);b.at('CookingStand_Smelter_Electric',4.6,9.75,0) 
    b.at('Recycler',8.65,7.75,270);b.at('ResearchTable',8.28,6.55,90);b.at('Storage_Large',4.6,6.15);b.at('Storage_Large',5.45,6.15)
    for x in(3.1,9.7) : pass
    b.on('Lantern_Metal',5,6,'S',0,1.9);b.on('Lantern_Metal',7,6,'S',0,1.9);b.on('Lantern_Metal',5,6,'S',0,1.6,inside=False);b.on('Lantern_Metal',7,6,'S',0,1.6,inside=False)
    # fuel yard
    b.at('FuelTank',5,3);b.at('FuelTank',7,3);b.at('BiofuelExtractor_Advanced',9,3);b.at('BatteryCharger',3,3,270);b.at('BatteryCharger',4,3,270)
    b.at('BeeHive',4.0,.6);b.at('BeeHive',5.0,.6);b.at('Storage_Medium',9.3,1.9,180);b.at('Storage_Medium',10.2,1.9,180)
    b.at('Cropplot_Small_Tier3',6.2,.5);b.at('Cropplot_Small_Tier3',7.3,.5)
    b.at('Lantern_FireBasket',2.5,0);b.at('Lantern_FireBasket',9.5,0)
    b.pipe('Fuel',[(i,4) for i in range(1,12)]);b.pipe('Fuel',[(1,3),(1,2),(1,1),(1,0),(11,3),(11,2),(11,5),(11,6)])
    return b
if __name__=='__main__':
    b=works();b.rep();pipes(b.b)
    show(b,[((-9,10,-10),(9,2,8)),((29,12,25),(9,2,8)),((9,24,-5),(9,0,8),cut(2)),((9,22,0),(9,2.4,11),cut(4,2))])
