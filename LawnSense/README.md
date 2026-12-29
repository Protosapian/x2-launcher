# LawnSense

Cheat menu for the Steam version of Plants vs. Zombies GOTY (1.2.0.1096). MIT.

It runs inside the game. The game loads its sound library, `bass.dll`, from its own folder, so LawnSense is a `bass.dll` that passes every sound call on to the original, which has to be renamed `bass_real.dll`.
Once loaded it replaces one call in the running game (the one that draws the screen) and draws the menu with the game's own drawing functions. That is why it works in full screen.
The change is in memory only. No game file is edited, the copy protection is left alone, there is no network code and nothing starts with Windows.
On any other version of the game it does nothing except pass the sound calls on.

Build on Linux with mingw-w64 (`g++-mingw-w64-i686-posix`): `bash build.sh`, which runs

    i686-w64-mingw32-windres app.rc app.o
    i686-w64-mingw32-g++-posix -std=c++20 -O2 -Wall -s -static -shared main.cpp app.o bass.def -o ../dist/bass.dll -Wl,--no-insert-timestamp -lgdi32

- `bass.def`: the 95 sound functions passed on to `bass_real.dll`
- `engine.h`: the game's drawing functions, the version check and the hook
- `game.h`: addresses, and the nine small code changes with the bytes they replace
- `cheats.h`: what each cheat does
- `canvas.h`, `menu.h`: drawing the menu
- `main.cpp`: keys, mouse, settings, ESP
