export DOTNET_ROOT=/opt/dotnet8 PATH=/opt/dotnet8:$PATH TML=$HOME/tml FONT=$HOME/ts/TerraSense/font.bin
cd ~/ts/shot; dotnet build -v q -nologo -p:TML=$TML -o /tmp/shotbin 2>&1 | grep -E 'error|Warn|Elapsed' | sort -u | head
mkdir -p /tmp/shots; cd /tmp/shotbin
export LD_LIBRARY_PATH=$TML/Libraries/Native/Linux SDL_AUDIODRIVER=dummy FNA3D_FORCE_DRIVER=OpenGL
cp $TML/Libraries/Native/Linux/* .; for l in SDL2:libSDL2-2.0.so.0 FNA3D:libFNA3D.so.0 FAudio:libFAudio.so.0; do ln -sf ${l#*:} lib${l%%:*}.so; done
timeout 60 xvfb-run -a -s "-screen 0 1920x1080x24" dotnet shot.dll /tmp/shots 2>&1 | tail -12; ls -la /tmp/shots
