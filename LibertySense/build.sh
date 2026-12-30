#!/bin/sh
set -e
IMGUI=${IMGUI:-imgui}
CXX="x86_64-w64-mingw32-g++-posix -std=c++20 -O2 -ffunction-sections -fdata-sections -I$IMGUI -I$IMGUI/backends -ffile-prefix-map=$IMGUI=imgui"
mkdir -p obj
for f in imgui imgui_draw imgui_tables imgui_widgets backends/imgui_impl_dx11 backends/imgui_impl_dx12; do
    [ -f obj/$(basename $f).o ] || $CXX "-DPFN_D3D12_SERIALIZE_ROOT_SIGNATURE=decltype(&D3D12SerializeRootSignature)" -c $IMGUI/$f.cpp -o obj/$(basename $f).o &
done
wait
x86_64-w64-mingw32-windres version.rc -o version.o
$CXX $FLAGS -Wall -s -shared -static -Wl,--gc-sections -Wl,--no-insert-timestamp main.cpp version.o forward.S version.def obj/*.o -o ${OUT:-version.dll} -ld3d11 -ld3d12 -ldxgi -ld3dcompiler -ldxguid
