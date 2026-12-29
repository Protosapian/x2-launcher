set -e
cd "$(dirname "$0")"; I=${IMGUI:?path to ImGui 1.91.8}; N=${INC:?folder with json.hpp, stb_image.h, miniz.c, miniz.h}; B=../obj; mkdir -p $B
X=x86_64-w64-mingw32; FL="-std=c++20 -O2 -I$I -I$I/backends -I$N -D_WIN32_WINNT=0x0A00 -DUNICODE -D_UNICODE -DNOMINMAX -DIMGUI_DEFINE_MATH_OPERATORS"
for f in $I/imgui.cpp $I/imgui_draw.cpp $I/imgui_tables.cpp $I/imgui_widgets.cpp $I/backends/imgui_impl_win32.cpp $I/backends/imgui_impl_dx11.cpp; do o=$B/$(basename $f .cpp).o; [ -f $o ] || $X-g++-posix $FL -c $f -o $o & done; wait
[ -f $B/miniz.o ] || $X-gcc -O2 -I$N -c $N/miniz.c -o $B/miniz.o
$X-windres app.rc $B/app.o
$X-g++-posix $FL main.cpp $B/*.o -o "../dist/x2.exe" -mwindows -municode -static -s -Wl,--no-insert-timestamp -ld3d11 -ldxgi -ld3dcompiler -ldwmapi -limm32 -lgdi32 -lshell32 -lole32 -luuid -lversion -lwinhttp -lbcrypt
