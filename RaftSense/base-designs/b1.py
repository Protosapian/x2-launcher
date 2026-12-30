from kit import *
def cottage():
    b=Kit('Cozy Cottage')
    b.deck([(i,j) for i in range(8) for j in range(8)])
    b.nets([(i,8) for i in range(8)],False)
    sp={(3,2,'S'):'door',(2,2,'S'):'win',(5,2,'S'):'win',(1,4,'W'):'win',(6,4,'E'):'win',(2,5,'N'):'win',(5,5,'N'):'win'}
    b.room(1,6,2,5,0,sp,col=(25,25))
    for x in(.5,6.5):
        for z in(1.5,5.5): b.pil(x,z,0,col=(39,39))
    b.gable(1,6,2,5,2,'x',m='w',col=(1,1),wcol=(25,25))
    for e in range(8):
        if e not in(3,): b.w(e,0,'S',0,'fence',col=(25,25))
    for j in(0,1): b.w(0,j,'W',0,'fence',col=(25,25));b.w(7,j,'E',0,'fence',col=(25,25))
    b.at('Bed_Wood',1.6,4.95,0);b.at('Storage_Medium',6,5.1,180);b.at('Storage_Medium',5.1,5.1,180)
    b.at('ResearchTable',6.05,3.4,180);b.at('Rug_Round_Large',3.5,3.6);b.at('Sofa',1.2,3.2,90)
    b.at('Lantern_Metal',1,2.05);b.at('Utopia_Plant_1',2,2.0)
    b.on('Lantern_Basic',4,2,'S',0,1.5);b.on('Lantern_Basic',3,5,'N',0,1.5);b.on('Lantern_Basic',4,2,'S',0,1.5,inside=False)
    b.on('Clock_Basic',4,5,'N',0,1.5);b.on('Painting_Crafted_2',1,3,'W',0,1.5);b.on('Shelf_Small_Basic',6,3,'E',0,1.6)
    b.at('CookingStand_Food_Two',6.1,.65,0);b.at('CookingStand_Purifier_Two',4.4,.45,0);b.at('CookingStand_Smelter',7.0,5.8,0)
    b.at('Cropplot_Medium',1.1,.2,0);b.at('Cropplot_Medium',1.1,1.02,0)
    b.at('Cropplot_Large',2,6.7,0)
    b.at('SteeringWheel',4,7,0);b.at('Sail',5.4,6.6,0);b.at('Anchor_Throwable',0,7,90);b.at('Lantern_FireBasket',7,7)
    b.at('Scarecrow',0,.65,0)
    return b
if __name__=='__main__':
    b=cottage();b.rep()
    render(b.b,'a.png',(-6,7,-9),(5.2,1,5));render(b.b,'c.png',(5.2,17,-2),(5.2,0,5),skip=lambda k:'Roof' in k.n or 'Slope' in k.n)
    from PIL import Image
    x=[Image.open(f).resize((880,560)) for f in('a.png','c.png')];o=Image.new('RGB',(1760,560));o.paste(x[0],(0,0));o.paste(x[1],(880,0));o.save('o.png')
