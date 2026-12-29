#!/bin/bash
cd ~/gf; timeout 100 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy --resolution ${R:-800x450} -s src/shot.gd -- "$@" 2>&1 | grep -E 'ERROR|SCRIPT|error' | head
