export LITE=1 R=800x450
(~/bk/play.sh hud:0 w:40 t:gun_up w:60 s:a2 t:sight w:30 d:aim w:50 s:a4 | grep -E 'ERR|SCR')&
(~/bk/play.sh hud:0 w:40 t:slot4 w:70 t:gun_up w:40 s:b2 t:gun_up w:40 s:b3 d:aim w:60 s:b4 | grep -E 'ERR|SCR')&
(~/bk/play.sh hud:0 w:40 t:slot2 w:80 t:gun_up w:40 s:c2 t:gun_up w:40 s:c3 | grep -E 'ERR|SCR')& wait
cd ~/pv/o; montage a2.jpg a4.jpg b2.jpg b3.jpg b4.jpg c2.jpg c3.jpg -tile 3x -geometry 660x371+2+2 ../s.jpg
