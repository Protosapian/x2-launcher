# StardewSense 1.0.0

Skeet-style cheat menu for Stardew Valley 1.6.14 or newer. Runs as a SMAPI mod.

Cheats work alone or on a farm you host. On a friend's farm only the visuals work.

## Install

1. SMAPI has to be in the game folder. Get it from https://smapi.io, or unpack SMAPI-4.5.2-windows.zip there and copy `Stardew Valley.deps.json` to `StardewModdingAPI.deps.json`.
2. Unpack StardewSense-1.0.0.zip into the game folder. It lands in `Mods/StardewSense`.
3. Start the game with `StardewModdingAPI.exe`. The normal Play button starts the game without mods.

## Keys

- Insert: menu
- F6: walk through walls
- F7: teleport to the mouse (tick it in the World tab first)
- F8: drop a ladder in the mines (tick it in the World tab first)

Right click any option that shows a key to change how it works. Settings saved as "default" load by themselves.

## Tabs

Player, Money, Farm, Animals and people, Fishing, World, Items, Visuals, Presets.

## Build

`dotnet build -c Release -p:Game="path to Stardew Valley with SMAPI installed"`
