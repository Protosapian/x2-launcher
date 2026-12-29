export LITE=1 R=800x500
C="cam:1.6:1.5:-3.2:0:.95:-6:42"
(~/bk/play.sh hud:0 npc:0:-6 w:20 $C s:f1 shoot:Spine2:5.56x45:0:5 w:3 s:f2 shoot:Spine2:5.56x45:0:5 w:6 shoot:Spine2:5.56x45:0:5 w:25 s:f3 w:200 cam:1.6:1.7:-4:0:.2:-6:42 s:f4 2>/dev/null | grep -v load)&
(~/bk/play.sh hud:0 npc:0:-6 w:20 $C shoot:Head:5.56x45:0:5 w:3 s:g1 w:14 s:g2 shoot:Head:5.56x45:0:5 w:200 cam:1.6:1.7:-4:0:.2:-6:42 s:g3 2>/dev/null | grep -v load)&
(~/bk/play.sh hud:0 npc:0:-6 w:20 $C shoot:LeftLeg:12ga:0:5 w:4 s:i1 w:30 s:i2 shoot:LeftForeArm:12ga:0:5 w:3 shoot:LeftForeArm:12ga:0:5 w:160 cam:1.6:1.7:-4:0:.2:-6:42 s:i3 2>/dev/null | grep -v load)& wait
cd ~/pv/o;  montage f[1-4].jpg g[1-3].jpg i[1-3].jpg -tile 4x -geometry 500x312+2+2 ../s.jpg
