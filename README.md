# Source code

The code of everything in [the launcher](https://github.com/Protosapian/x2-launcher). [Download all of it as a zip](https://github.com/Protosapian/x2-launcher/archive/refs/heads/source.zip).

| Folder | What it is | Language |
| --- | --- | --- |
| Launcher | The launcher itself. Build with `build.sh` (mingw-w64, Dear ImGui 1.91.8) | C++ |
| RavenSense | Ravenfield menu (BepInEx). Needs the game's own DLLs to build | C# |
| RaftSense | Raft menu (BepInEx). Needs the game's own DLLs to build | C# |
| DeadSense | SurrounDead menu (UE4SS). Runs as it is | Lua |
| HalfSense | Half-Life 2 menu. `source/build.sh` makes the exact exe that the launcher installs | C++ |
| SandSense | Garry's Mod menu. Runs as it is | Lua |
| CookieSense | Cookie Clicker menu. Runs as it is | JavaScript |
| StardewSense | Stardew Valley menu (SMAPI). Needs the game and SMAPI to build | C# |
| TerraSense | Terraria menu (tModLoader). Build it in tModLoader's Mod Sources | C# |
| PeopleSense | People Playground menu (BepInEx). Needs the game's own DLLs to build | C# |
| BoxSense | WorldBox menu (BepInEx). Needs the game's own DLLs to build | C# |
| KerbalSense | Kerbal Space Program menu. Needs the game's own DLLs to build | C# |
| LawnSense | Plants vs. Zombies menu that runs inside the game, as a stand-in for its sound DLL | C++ |
| MarketSense | Supermarket Simulator menu (BepInEx 6). Needs the game's own DLLs to build | C# |
| UnderSense | Undertale menu. Patches its own copy of the game's data, no game files in here | C++, GML |
| EscapistsSense | The Escapists 2 menu (BepInEx, 32-bit). Needs the game's own DLLs to build | C# |
| GoatSense | Goat Simulator menu that runs inside the game | C++ |
| MeticSense | MemeticBox menu that runs inside the game | C++ |
| LibertySense | GTA III Definitive Edition menu that runs inside the game | C++ |
| SkillShop | Minecraft 1.8.9 Forge mod | Java, Python |
| X2 | Minecraft Fabric mod | Java |
| MeteorLyrics | Meteor Client addon | Java |
| Gunfield, BLOCKSIDE | Godot games. Only the code is here, the models and sounds are in the game downloads | GDScript, Python |

## License

The code is under the [MIT license](LICENSE), except MeteorLyrics, which is CC0 (see its own LICENSE).

These parts belong to other people and keep their own licenses: Dear ImGui (HalfSense/source/imgui), NLayer (RavenSense/lib), nlohmann/json, miniz and stb_image (Launcher), the Gradle wrappers, and the models and sounds in the games. Some Skill Shop textures are recolored Minecraft ones and belong to Mojang.

HalfSense SHA-256: `08dbe1bb9c7788492f3310aa54da32e2f8459356358c3a6bee1e4237eb285c68`
