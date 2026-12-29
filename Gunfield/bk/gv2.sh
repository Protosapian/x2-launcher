export LITE=1 R=960x540
(~/bk/play.sh hud:0 w:20 t:slot4 w:60 s:b1 t:gun_up w:35 s:b2 d:aim w:50 s:b4 2>/dev/null| grep -E 'ERR|SCR')& (~/bk/play.sh hud:0 w:20 t:slot2 w:70 s:c1 t:gun_up w:35 s:c2 d:aim w:50 s:c4 2>/dev/null| grep -E 'ERR|SCR')& (R=700x500 ~/bk/s.sh glock 0,0,0,0,0 40 @-.32,.05,.05,0,-.03,.03 idle:.1 @.32,.05,.05,0,-.03,.03 idle:.1)& wait
cd ~/pv/o; montage b1.jpg b2.jpg b4.jpg c1.jpg c2.jpg c4.jpg s_glock_1_idle_.1.jpg s_glock_2_idle_.1.jpg -tile 3x -geometry 660x400+2+2 ../s.jpg
