# UnderSense

Cheat menu for Undertale 1.08 on Steam. One `version.dll` next to `UNDERTALE.exe`.

- On the first start it patches a copy of the player's own `data.win` and keeps it in `AppData\Local\UnderSense`. The original is only read. Any other game version starts without cheats.
- The game's file calls are pointed at that copy, and at a copy of the save, so the real save stays as it was.
- No game files are in here. `undersense.patch` is only the difference and is useless without the original.

## Build

The DLL (Linux, i686 mingw-w64, Dear ImGui 1.91.8, miniz):

    IMGUI=/path/to/imgui INC=/path/to/miniz PATCH=undersense.patch OUT=out bash build.sh

The patch, only after changing `opts.h`, `game/` or `patcher/` (.NET 10, UndertaleModLib, `pip install bsdiff4`):

    dotnet build patcher -p:UMT=/path/to/UndertaleModLib/dlls -o pbin
    dotnet pbin/patcher.dll data.win . new.win
    python3 makepatch.py data.win new.win undersense.patch

`opts.h` is shared by the patch and the DLL, so rebuild both when it changes.
`EXTRA=-DUS_TEST` adds `test/remote.h`, which drives the menu from a text file for testing. Release builds don't have it.
