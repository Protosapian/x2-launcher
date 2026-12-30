from kit import *
def farm():
    b=Kit('Greenhouse Farm');W=(25,25);G=(8,8)
    b.deck([(i,j) for i in range(12) for j in range(11)]);b.nets([(i,11) for i in range(12)])
    b.room(1,6,4,9,0,{(3,4,'S'):None,(4,4,'S'):None},col=W,base='win')
    for x in(.5,6.5):
        for z in(3.5,9.5): b.pil(x,z,0,col=G)
    for x in(2.5,4.5): b.pil(x,3.5,0,col=G)
    b.k('w','half',3,2,3.5,180,W) if 0 else None
    # carry the roof over the open archway
    b.k('w','floor',3,2,3,0,G);b.k('w','floor',4,2,3,0,G)
    b.hip(1,6,4,9,2,col=G)
    for c in((1,7),(3,7),(4,7),(6,7),(2,8),(5,8),(1,8),(3,8),(4,8),(6,8),(1,6),(6,6)): b.at('Cropplot_Medium_Tier3',c[0]+{1:.02,6:-.02}.get(c[0],0),c[1])
    b.at('Sprinkler',2,7);b.at('Sprinkler',5,7)
    b.at('Electric_Purifier',4,0,90);b.at('WaterTank',2,2,90)
    for i in(0,1,2,5,6): b.at('Utopia_Plant_%d'%(i%3+1),i+.8 if i<3 else i,9.0) if 0 else None
    b.at('Storage_Large',1.2,9.1,180);b.at('Storage_Large',2.2,9.1,180);b.at('Storage_Large',4.8,9.1,180);b.at('Storage_Large',5.8,9.1,180);b.at('CookingStand_Purifier_Two',3.5,9.0,0) if 0 else None
    b.on('Lantern_Metal',2,4,'S',0,1.9) if 0 else None
    b.at('Lantern_Metal',.75,4.75) ;b.at('Lantern_Metal',6.25,4.75)
    # pasture
    for i in range(8,12):
        for j in range(7,11): b.at('Cropplot_Grass',i,j)
    for i in range(8,12): b.w(i,10,'N',0,'fence',col=W);b.w(i,7,'S',0,'gate' if 0 else ('fence' if i!=9 else 'gate'),col=W)
    for j in range(7,11): b.w(8,j,'W',0,'fence',col=W);b.w(11,j,'E',0,'fence',col=W)
    # bees and fruit trees
    b.at('BeeHive',8.0,5.6,180);b.at('BeeHive',9.0,5.6,180);b.at('BeeHive',10.0,5.6,180)
    for i in range(3): b.at('Cropplot_Small_Tier3',7.6+i*1.1,4.5)
    b.at('Cropplot_Large_Tier3',11,3.2);b.at('Cropplot_Large_Tier3',11,1.2);b.at('Cropplot_Large_Tier3',11,5.2);b.at('Cropplot_Large_Tier3',0,.2)
    b.at('Scarecrow_Advanced',7.4,3.0,180);b.at('Scarecrow_Advanced',.1,6,90);b.at('BirdsNest',0,8);b.at('BirdsNest',0,9.2)
    # farm kitchen
    for x,z in((6.5,-.5),(9.5,-.5),(6.5,2.5),(9.5,2.5),(8.5,1.5),(7.5,.5)): b.pil(x,z,0,col=G)
    b.floor(7,9,0,2,2,col=W)
    b.at('CookingPot',7,.3,0);b.at('Juicer',9.1,.4,0);b.at('CookingStand_Food_Two',8,2.0,0);b.at('Fridge',7,1.9,180);b.at('Table_Round_Small',8.05,.8);b.at('BiofuelExtractor',9.1,1.9)
    b.hang('Lantern_Basic',8,1,2)
    b.pipe('Water',[(4,1),(4,2),(3,2)]);b.pipe('Water',[(3,3),(3,4),(3,5),(3,6),(2,6),(4,6),(5,6)])
    b.at('SteeringWheel',0,10,0);b.at('Sail',6.0,10,0) if 0 else None
    return b
if __name__=='__main__':
    b=farm();b.rep();pipes(b.b)
    show(b,[((-7,9,-10),(8,1,6)),((25,9,24),(8,1,6)),((8,21,-4),(8,0,7.2),cut(2)),((5,5,3),(6,.5,12),cut(2))])
