# CaptionMod for GoldSource games

This project builds **one add-on** for GoldSource games: **CaptionMod**.

GoldSource is the game engine used by Half-Life, Opposing Force,
Counter-Strike, and many other mods.

CaptionMod shows subtitles in the game, like the subtitles on a video.
It also changes some game text, and gives the chat box a new style.

**Important:** this project is made for GoldSource games only.
It is not made for Sven Co-op (its engine is called SvEngine).
If you play Sven Co-op, do not use this project — use the full
MetaHookSv project instead.

This project was made from the big MetaHookSv project. All other add-ons
were removed. Only the files CaptionMod needs are left:

* **MetaHook** — the program that starts the game and loads the add-ons.
* **CaptionMod** — the subtitle add-on.
* **VGUI2Extension** — a helper add-on. CaptionMod does not work without it.

There is no ready-made download file. You build the files yourself first
(see "Build" below), then copy them into the game by hand.
There is no installer program in this project.

## GoldSource engines that work

| Engine | Works? |
| --- | --- |
| GoldSrc_legacy (before build 6153) | Yes |
| GoldSrc_new (build 8684 and newer) | Yes |
| GoldSrc_HL25 (build 9884 and newer) | Yes |

## Build

You need these free programs on your computer:

1. [Visual Studio 2022](https://visualstudio.microsoft.com/) (with the
   "Desktop development with C++" part selected)
2. [CMake](https://cmake.org/download/)
3. [Git for Windows](https://gitforwindows.org/)
4. [Python 3](https://www.python.org/downloads/) — used to download the
   small game-data files while building

Then open PowerShell and run:

```powershell
git clone --recursive https://github.com/MetaHookSv/MetaHookSv
cd MetaHookSv
cmake -S . -B build/x86/Release -G "Visual Studio 17 2022" -A Win32
cmake --build build/x86/Release --config Release
cmake --install build/x86/Release --config Release
```

The finished files are in `install/x86/Release`.

> **Please note:** use the CMake that comes with Visual Studio, not the
> newest CMake from the internet. The newest CMake (version 4) stops with
> an error in one old part of the project. Visual Studio's CMake lives at
> `C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe`
> (this project was test-built with it, with no errors).

For a test (debug) build, use `build/x86/Debug` and `--config Debug` instead.

## Install by hand (GoldSource games)

Example: you want to play Half-Life: Opposing Force. Its mod folder is
called `gearbox`. The same steps work for Half-Life (`valve`),
Counter-Strike (`cstrike`), and other GoldSource mods.

1. Copy `MetaHook.exe` into the game folder (for Half-Life, that is the
   `Half-Life` folder where `hl.exe` is).
   * This project has no `MetaHook_blob.exe`. Games with a "blob" engine
     need that file from the full MetaHookSv project instead.

2. Copy the files from `install/x86/Release` into your **mod folder**
   (for example `gearbox`), and replace files when Windows asks:
   * Copy the contents of the `svencoop/` folder into the mod folder.
     (Yes, the folder is named "svencoop" — that is an old name from
     before this project was cut down. Its files are the common files
     every GoldSource mod uses, like `metahook/` and `captionmod/`.)
   * Copy `platform/` into the game folder (next to `hl.exe`).
   * If your mod has its own folder in the install output (for example
     `gearbox/` or `echoes/`), copy that folder into the game folder too.
   * This build does not include `SDL2.dll` / `SDL3.dll`. Most GoldSource
     games do not need them, and the project was tested without them.
     If your game cannot type in other languages (for example Chinese
     or Japanese), copy those two files in from the full MetaHookSv
     release.

3. In the mod's `metahook/configs/` folder, copy `plugins_goldsrc.lst`
   to `plugins.lst`, if no `plugins.lst` file is there yet.
   The list has only two lines: `VGUI2Extension.dll` first, then
   `CaptionMod.dll`. Keep this order.

4. Start the game with MetaHook:

```powershell
MetaHook.exe -insecure -game gearbox
```

(Use your mod's folder name instead of `gearbox`.)

If CaptionMod cannot find `VGUI2Extension.dll`, the game stops with an
error message. That helper file must be in the mod's
`metahook/plugins/` folder.

## Two common problems

**The game stops for a few seconds now and then.**
Add `-nomaster` to the game's start options
(for example `MetaHook.exe -insecure -game gearbox -nomaster`).
This stops the game from asking a dead server list on the internet.

**Black screen in the main menu.**
Add `-gl` to the start options to use OpenGL graphics.

## The parts

* [MetaHook](https://github.com/MetaHookSv/MetaHook) — starts the game and loads add-ons
* [CaptionMod](https://github.com/MetaHookSv/CaptionMod) — subtitles, text translation, new chat box
* [VGUI2Extension](https://github.com/MetaHookSv/VGUI2Extension) — helper that CaptionMod needs

Everything else from the old MetaHookSv project (other add-ons, the
installer program, and other tools) was removed on purpose: this project
only builds CaptionMod, for GoldSource games only. (The `svencoop/`
folder name in the output is an old leftover — see the install steps
above. The Sven Co-op game-data files and subtitle dictionaries were
removed too.)
