export LITE=1 R=800x500
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:Head:5.56x45:0:5 w:5 cam:.6:1.95:-6.9:0:1.55:-6:22 s:g2 w:150 cam:.7:1.2:-8.0:0:.1:-7:36 s:g3 2>/dev/null | grep -E 'ERR|SCR')&
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:Head:12ga:0:5 w:5 cam:.8:1.9:-4.8:0:1.5:-6:30 s:h1 w:150 cam:1.2:1.5:-4.6:.1:.1:-6:44 s:h2 2>/dev/null | grep -E 'ERR|SCR')&
(~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:LeftForeArm:12ga:0:5 w:2 shoot:LeftForeArm:12ga:0:5 w:6 cam:.9:1.4:-4.6:.1:1.1:-6:36 s:j1 2>/dev/null | grep -E 'ERR|SCR')&
(LITE= ~/bk/play.sh hud:0 npc:0:-6 w:20 shoot:Spine2:7.62x39:0:5 w:6 shoot:Spine1:7.62x39:0:5 w:160 cam:1.2:1.6:-4.4:.1:.1:-6:44 s:k1 2>/dev/null | grep -E 'ERR|SCR')& wait
cd ~/pv/o; montage g2.jpg g3.jpg h1.jpg h2.jpg j1.jpg k1.jpg -tile 3x -geometry 660x412+2+2 ../s.jpg
