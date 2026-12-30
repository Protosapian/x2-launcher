from kit import *
def lodge():
    b=Kit('Two Story Lodge');W=(34,34);R=(23,23)
    b.deck([(i,j) for i in range(9) for j in range(10)]);b.nets([(i,10) for i in range(9)])
    sp={(4,2,'S'):'door',(2,2,'S'):'win',(6,2,'S'):'win',(7,3,'E'):'win',(7,6,'E'):'win',(1,6,'W'):'win',(3,7,'N'):'win',(5,7,'N'):'win'}
    b.room(1,7,2,7,0,sp)
    for x in(.5,7.5):
        for z in(1.5,7.5): b.pil(x,z,0,col=(39,39))
    hole=[(1,3),(1,4)]
    b.steps(1,3,'N',0)
    for x in(.5,2.5,5.5,7.5): b.pil(x,-.5,0,col=(39,39))
    b.floor(1,7,0,7,2,hole,auto=True,avoid={(.5,3.5),(1.5,3.5),(1.5,2.5),(1.5,4.5),(3.5,1.5),(4.5,1.5)})
    sp={(4,2,'S'):'door',(2,2,'S'):'win',(6,2,'S'):'win',(7,3,'E'):'win',(7,6,'E'):'win',(1,3,'W'):'win',(1,6,'W'):'win',(2,7,'N'):'win',(6,7,'N'):'win'}
    b.room(1,7,2,7,2,sp,col=W)
    for x in(.5,7.5):
        for z in(1.5,7.5): b.pil(x,z,2,col=(39,39))
    b.gable(1,7,2,7,4,'x',col=R,wcol=W)
    for i in range(1,8): b.w(i,0,'S',2,'fence')
    for j in(0,1): b.w(1,j,'W',2,'fence');b.w(7,j,'E',2,'fence')
    for k in((2,3,'W',2),(2,4,'W',2),(1,3,'S',2)): b.w(*k,'fence')
    for i in(0,1,2,6,7,8): b.w(i,0,'S',0,'fence')
    # downstairs
    b.at('Lantern_Fireplace',4,7.1,180);b.at('Sofa3Seat',4,4.35,0);b.at('Rug_Rectangle',4,5.7,90)
    b.at('Fridge',7,7.0,180);b.at('CookingPot',7,5.6,0);b.at('Juicer',6.95,4.0,0)
    b.at('Table_Round',5.9,2.75,0);b.at('Chair_Wood',5.2,2.75,90);b.at('Bed_Hammock',2.9,2.9,0) if 0 else None
    b.at('Storage_Large',1.8,7.05,180);b.at('Storage_Large',2.7,7.05,180);b.at('Storage_Medium',3.2,2.0,0) if 0 else None
    b.on('Lantern_Basic',5,7,'N',0,1.0) if 0 else None
    b.on('Lantern_Basic',3,2,'S',0,1.5);b.on('Lantern_Basic',5,2,'S',0,1.5);b.on('Lantern_Basic',7,5,'E',0,1.85)
    b.on('Clock_Fine',2,7,'N',0,1.7)
    # porch
    b.on('Lantern_Basic',3,2,'S',0,1.5,inside=False);b.on('Lantern_Basic',5,2,'S',0,1.5,inside=False)
    b.at('Chair_Wood',1.7,1.0,180);b.at('Chair_Wood',6.4,1.0,180);b.at('Utopia_Plant_1',2.6,1.2);b.at('Utopia_Plant_1',5.45,1.2)
    # upstairs
    b.at('Bed_Wood',6.4,6.6,0,2);b.at('Rug_Round_Large',5.9,5.3,0,2);b.at('Wardrobe',7,4.6,180,2);b.at('Cupboard_Medium',6.6,2.05,0,2)
    b.at('Bed_Wood',2.4,6.6,0,2);b.at('Cupboard_Small',1.1,5.4,90,2);b.at('ResearchTable',4.1,6.6,90,2);b.at('Bookpile_Standing',3.4,2.0,0,2)
    b.on('Lantern_Metal',5,2,'S',2,1.5);b.on('Lantern_Metal',3,2,'S',2,1.5);b.on('Lantern_Metal',4,7,'N',2,1.5);b.on('Painting_Crafted_1',5,7,'N',2,1.4);b.on('Painting_Crafted_4',7,5,'E',2,1.4)
    b.at('Bed_Hammock',5.4,.75,0,2);b.at('Utopia_Plant_2',1.0,1.2,0,2);b.on('Lantern_Metal',3,2,'S',2,1.5,inside=False);b.on('Lantern_Metal',5,2,'S',2,1.5,inside=False)
    # yard
    b.at('SteeringWheel',4,9,0);b.at('Sail',2,8.7,0);b.at('CookingStand_Smelter',6.4,8.6,0);b.at('CookingStand_Food_Two',7.9,8.7,90)
    b.at('Cropplot_Medium',8.2,2.4,90);b.at('Cropplot_Medium',8.2,4.0,90);b.at('Cropplot_Medium',-.15,2.4,90);b.at('Cropplot_Medium',-.15,4.0,90);b.at('CookingStand_Purifier_Two',0,6.4,0);b.at('Lantern_FireBasket',0,8.9)
    return b
if __name__=='__main__':
    b=lodge();b.rep();pipes(b.b)
    show(b,[((-7,8,-9),(6,2.4,6)),((19,9,21),(6,2.4,6)),((6,16,-3),(6,0,6.6),cut(2)),((6,18,-3),(6,2.4,6.6),cut(4,2))])
