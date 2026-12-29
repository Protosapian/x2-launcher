export LITE=1 R=800x450
(~/bk/play.sh hud:0 w:30 look:0:-60 w:20 s:e1 d:fwd w:50 s:e2 u:fwd t:crouch w:60 s:e4 2>/dev/null)& (~/bk/play.sh hud:0 w:30 look:0:-80 t:slot4 w:70 s:e5 d:right w:50 s:e6 u:right d:fwd w:30 s:e3 2>/dev/null)& wait
cd ~/pv/o;  montage e[1-6].jpg -tile 3x -geometry 660x371+2+2 ../s.jpg
