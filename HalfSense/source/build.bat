@echo off
cd /d "%~dp0"
python -m pip install ziglang || exit /b 1
python -m ziglang c++ -target x86_64-windows-gnu -std=c++20 -O2 -s -Iimgui main.cpp imgui/imgui.cpp imgui/imgui_draw.cpp imgui/imgui_tables.cpp imgui/imgui_widgets.cpp imgui/imgui_impl_win32.cpp imgui/imgui_impl_dx11.cpp -o ../X2HL2.exe -ld3d11 -ldxgi -ld3dcompiler_47 -ldwmapi -lgdi32 -limm32 -luser32 -lshell32 -ladvapi32 -Wl,--subsystem,windows
