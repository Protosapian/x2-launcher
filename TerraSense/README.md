# TerraSense source
Build: put the `TerraSense` folder in `Documents/My Games/Terraria/tModLoader/ModSources` and press Build + Reload, or run
`dotnet tModLoader.dll -server -build <path to TerraSense>` from the tModLoader folder.

- `tools/bakefont.py` makes `font.bin` from DejaVu Sans (free licence, https://dejavu-fonts.github.io/License.html), `tools/icon.py` makes the icon.
- `test/` runs the cheats inside a real tModLoader server, `shot/` draws the menu to pictures with FNA. Both expect a Linux machine and a copy of tModLoader in `~/tml`.
