set -e
cd "$(dirname "$0")"
mkdir -p ../dist
x86_64-w64-mingw32-windres app.rc app.o
x86_64-w64-mingw32-g++-posix -std=c++20 -O2 -Wall -s -static main.cpp app.o -o ../dist/LawnSense.exe -mwindows -Wl,--no-insert-timestamp -lgdi32 -lshell32
rm app.o
