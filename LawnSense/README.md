# LawnSense

Cheat menu for the Steam version of Plants vs. Zombies GOTY (1.2.0.1096). MIT.

It is a separate program. It opens the running game with `OpenProcess`, reads and writes its memory, and draws the menu in its own window on top.
It puts no files in the game folder, loads no DLL into the game, has no network code and doesn't start with Windows.
The game's copy protection is left alone: start the game through Steam as usual, and LawnSense waits for it.

Build on Linux with mingw-w64 (`g++-mingw-w64-x86-64`): `bash build.sh`. The exe lands in `../dist`.

- `game.h`: finding the game, checking its version, addresses, and the nine small code changes with the bytes they replace
- `cheats.h`: what each cheat does
- `canvas.h`, `menu.h`: drawing
- `main.cpp`: windows, keys, settings
