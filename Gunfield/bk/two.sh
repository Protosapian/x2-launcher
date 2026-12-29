export LITE=1 R=800x450
(~/bk/play.sh hud:0 w:90 s:a1 t:gun_up w:40 s:a2 t:gun_up w:40 s:a3 t:sight w:30 d:aim w:50 s:a4 u:aim w:30 t:sight w:5 d:aim w:50 s:a5 | grep -v cpu-note)&
(~/bk/play.sh hud:0 w:40 t:slot4 w:70 s:b1 t:gun_up w:40 s:b2 t:gun_up w:40 s:b3 d:aim w:60 s:b4 | grep -v cpu-note)& wait; cd ~/pv/o; montage a?.jpg b?.jpg -tile 2x -geometry 800x450+2+2 ../w.jpg
