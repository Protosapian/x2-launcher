#!/bin/bash
set -e
cd "$(dirname "$0")"; I=${IMGUI:?path to ImGui 1.91.8}; N=${INC:?folder with miniz.c and miniz.h}; P=$(realpath "${PATCH:?undersense.patch made by makepatch.py}"); O=${OUT:-out}; mkdir -p $O/obj
X=i686-w64-mingw32; F="-O2 -DNDEBUG -I$I -I$I/backends -I$N -I. -DUNICODE -D_UNICODE -DNOMINMAX -DIMGUI_DEFINE_MATH_OPERATORS -D_WIN32_WINNT=0x0601"
for f in $I/imgui.cpp $I/imgui_draw.cpp $I/imgui_tables.cpp $I/imgui_widgets.cpp $I/backends/imgui_impl_win32.cpp $I/backends/imgui_impl_dx9.cpp; do o=$O/obj/$(basename $f .cpp).o; [ -f $o ] || $X-g++-posix $F -c $f -o $o & done; wait
[ -f $O/obj/miniz.o ] || $X-gcc -O2 -I$N -c $N/miniz.c -o $O/obj/miniz.o
cp "$P" $O/obj/patch.bin; (cd $O/obj && $X-windres -DPATCHFILE='\"patch.bin\"' -I. "$OLDPWD/loader/version.rc" res.o)
$X-g++-posix -std=c++20 $F $EXTRA loader/main.cpp $O/obj/*.o loader/exports.def -shared -static -s -Wl,--no-insert-timestamp,--enable-stdcall-fixup -o $O/version.dll -ld3d9 -lgdi32 -ldwmapi -limm32 -lshell32 -lole32
