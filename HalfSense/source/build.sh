#!/bin/sh
# The released HalfSense is this exact command with mingw-w64 GCC 13.
cd "$(dirname "$0")"
x86_64-w64-mingw32-g++-posix -std=c++20 -O2 -s -static -mwindows -Wl,--no-insert-timestamp -Iimgui main.cpp imgui/imgui.cpp imgui/imgui_draw.cpp imgui/imgui_tables.cpp imgui/imgui_widgets.cpp imgui/imgui_impl_win32.cpp imgui/imgui_impl_dx11.cpp -o "${1:-../X2HL2.exe}" -ld3d11 -ldxgi -ld3dcompiler_47 -ldwmapi -lgdi32 -limm32 -luser32 -lshell32 -ladvapi32
