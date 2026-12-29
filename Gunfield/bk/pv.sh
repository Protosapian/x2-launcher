export LITE=1 R=960x540
(~/bk/play.sh hud:0 w:20 t:slot4 w:60 s:b1 t:gun_up w:35 s:b2 d:aim w:50 s:b4 2>/dev/null| grep -E 'ERR|SCR')& (~/bk/play.sh hud:0 w:20 t:slot4 w:70 t:gun_up w:30 d:fire w:3 u:fire w:3 s:b8 w:30 t:reload w:14 s:b5 w:16 s:b6 w:22 s:b7 w:20 s:b9 2>/dev/null| grep -E 'ERR|SCR')& wait
cd ~/pv/o; montage b1.jpg b2.jpg b4.jpg b5.jpg b6.jpg b7.jpg b8.jpg b9.jpg -tile 3x -geometry 660x440+2+2 ../s.jpg
