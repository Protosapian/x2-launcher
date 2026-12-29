export LITE=1 R=800x500
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:Spine2:5.56x45:0:5 w:4 shoot:Spine2:7.62x39:.6:5 w:4 cam:.5:1.45:-4.7:0:1.25:-6:34 s:f1 cam:.7:1.5:-7.2:0:1.25:-6:34 s:f2 2>/dev/null | grep -v load)&
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:Head:5.56x45:0:5 w:2 cam:.8:1.75:-5.1:0:1.62:-6:26 s:g1 w:3 cam:.8:1.9:-6.8:0:1.5:-6:26 s:g2 2>/dev/null | grep -v load)&
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:LeftLeg:12ga:0:5 w:12 cam:1.3:.9:-4.6:.1:.5:-6:36 s:i1 w:150 cam:1.2:1.5:-4.6:.1:.1:-6:40 s:i2 2>/dev/null | grep -v load)& wait
cd ~/pv/o;  montage f[12].jpg g[12].jpg i[12].jpg -tile 3x -geometry 660x412+2+2 ../s.jpg
