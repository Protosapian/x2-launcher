cd ~/bk; H=$1
sed -i "s/glock) echo [.0-9]*;;/glock) echo $H;;/" go.sh; sed -i "s/\"glock\": [.0-9]*}/\"glock\": $H}/" ~/gf/src/view.gd; sed -i "s/{\"glock\":[.0-9]*}/{\"glock\":$H}/" ~/gf/src/mkanim.gd
./go.sh glock; R=640x460 LITE=1 ./s.sh glock 0,0,0,0,0 40 @-.32,.05,.05,0,-.03,.03 idle:.1 @.32,.05,.05,0,-.03,.03 idle:.1 @0,.12,.34,0,-.03,.03 idle:.1 @.12,-.05,-.34,0,-.03,.03 idle:.1
cd ~/pv/o; montage s_glock_[1234]_idle_.1.jpg -tile 2x -geometry 640x460+2+2 ../s.jpg
