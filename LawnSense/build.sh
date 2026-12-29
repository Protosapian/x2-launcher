set -e
cd "$(dirname "$0")"
mkdir -p ../dist
i686-w64-mingw32-windres app.rc app.o
i686-w64-mingw32-g++-posix -std=c++20 -O2 -Wall -s -static -shared main.cpp app.o bass.def -o ../dist/bass.dll -Wl,--no-insert-timestamp -lgdi32
rm app.o
