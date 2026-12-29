rm -f ~/pv/o/s_*
declare -A ZZ=([m4]=-.19 [akm]=-.24 [m870]=-.42 [glock]=-.05) YY=([m4]=.05 [akm]=.01 [m870]=.03 [glock]=0)
for g in "$@"; do z=${ZZ[$g]}; y=${YY[$g]}; (R=800x450 ~/bk/s.sh $g 0,0,0,0,0 58 %1 idle:0.1; mv ~/pv/o/s_${g}_1_idle_0.1.jpg ~/pv/o/s_${g}_b.jpg
R=800x500 ~/bk/s.sh $g 0,0,0,0,0 40 @.15,.2,-.45,0,$y,$z idle:.1 @-.15,.22,$z,0,$y,$z idle:.1) 2>&1 | grep -v inside & done; wait
cd ~/pv; montage o/s_*.jpg -tile 5x -geometry 560x350+2+2 s.jpg
