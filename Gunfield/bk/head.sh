export LITE=1 R=700x500
P='npc:0:-6 w:20'
(~/bk/play.sh hud:0 $P shoot:Head:5.56x45:0:5 w:10 camb:Head:.3:.35:-1.1:24 s:q1 camb:Head:-.8:.3:-.8:24 s:q2 2>/dev/null | grep -E 'ERR|SCR')& (~/bk/play.sh hud:0 $P shoot:Head:5.56x45:0:5 w:170 camb:Head:.4:1:-.7:26 s:q3 camb:Head:-.7:.8:.5:26 s:q4 2>/dev/null | grep -E 'ERR|SCR')& (~/bk/play.sh hud:0 $P shoot:Head:12ga:0:5 w:24 camb:Spine2:.5:.8:.8:26 s:q5 w:150 camb:Spine2:.5:.9:.8:30 s:q6 2>/dev/null | grep -E 'ERR|SCR')& wait; cd ~/pv/o; montage q[123456].jpg -tile 3x -geometry 660x471+2+2 ../s.jpg
