cd ~/city/tools; for k in "$@"; do while [ $(jobs -r | wc -l) -ge 4 ]; do sleep .3; done; (timeout 110 python3 guns3.py 0 $k 2>&1 | grep -E "Error|line .*in |done" | tail -4) & done; wait
