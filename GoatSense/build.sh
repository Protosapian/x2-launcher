#!/bin/sh
# Needs Dear ImGui 1.91.8: IMGUI=folder with its .cpp files and imgui_impl_dx9
set -e
CXX="i686-w64-mingw32-g++-posix -std=c++20 -O2 -ffunction-sections -fdata-sections -I$IMGUI -ffile-prefix-map=$IMGUI=imgui"
mkdir -p obj
for f in imgui imgui_draw imgui_tables imgui_widgets imgui_impl_dx9; do
    [ -f obj/$f.o ] || $CXX -c $IMGUI/$f.cpp -o obj/$f.o &
done
wait
i686-w64-mingw32-windres version.rc obj/version.res.o
$CXX $FLAGS -Wall -s -shared -static -Wl,--gc-sections -Wl,--kill-at main.cpp dinput8.def obj/*.o -o ${OUT:-dinput8.dll} -Wl,--no-insert-timestamp -lgdi32 -ldxguid
