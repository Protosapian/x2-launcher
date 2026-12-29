#!/bin/bash
cd ~/city/game; timeout ${T:-100} xvfb-run -a -s "-screen 0 1280x720x24" ~/dl/godot/eng/Godot_v4.6.2-stable_linux.x86_64 --path . --audio-driver Dummy ${FF:+--fixed-fps 60} --resolution ${R:-960x540} -s test.gd -- "$@" 2>&1 | grep -vE '^$|OpenGL|Godot|V-Sync|cpu-note|set_use_vsync' | head -${L:-25}
