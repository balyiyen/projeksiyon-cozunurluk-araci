<p align="right"><a href="README.md">🇹🇷 Türkçe</a> · <b>🇬🇧 English</b></p>

<p align="center">
  <img src="docs/kapak.jpg" alt="Night palace" width="100%">
</p>

<h1 align="center">Projection Resolution Tool</h1>

<p align="center"><i>Fixes the right/bottom crop on VGA projectors — local, no install.</i></p>

<p align="center">
  <img alt="" src="https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4?logo=windows&logoColor=white&style=flat-square">
  <img alt="" src="https://img.shields.io/badge/admin%20rights-none-c9a24a?style=flat-square">
  <img alt="" src="https://img.shields.io/badge/internet-not%20required-2b2620?style=flat-square">
</p>

<p align="center"><img src="docs/ayrac.svg" alt="" width="360"></p>

A small, fully local toolset for Windows laptops that fixes the **right/bottom
cropping** you get when presenting on a VGA projector.

No internet, no admin rights, no driver installation, and no need to know the
projector's brand or model.

## Screenshots

To see the interface before installing:

![The tool on the laptop and projector screens](docs/arac-iki-ekran.png)

Single-window views: [laptop screen](docs/arac-laptop.png) · [projector window](docs/arac-projeksiyon.png)

> The images show 1920×1200 selected as an example. Pick the correct mode for
> your device from the list or the preset buttons.

## What's the problem?

Most VGA cables don't carry the DDC/EDID lines (pins 12/15). Windows can't
identify the projector, treats it as a "Generic Non-PnP Monitor", and sends a
generic mode (usually 1024×768). If the projector's panel differs, it scales
the image "fill the screen" style and crops pixels at the edges.

The rule:

| Signal sent | Result |
|---|---|
| **Larger** than panel (e.g. 1920×1080 → 1280×768) | Scaled down, black bands; **no cropping** |
| **Same** as panel (1280×768) | 1:1, sharpest image |
| **Smaller** than panel (1024×768 → 1280×768) | Cropped right and bottom while scaling |

This tool lets you pick the right mode in seconds and automatically re-applies
it on future connections.

## ✨ Features

- 📋 **Smart list:** only 59–60 Hz modes, up to 1920×1200, sorted largest first.
- ⌨️ **Preset mode buttons:** 1280×768, 1024×768, 1280×720, 1280×800, 1920×1080.
- ▲▼ **Up/Down buttons:** step through the list and apply instantly.
- 🖼️ **Edge test:** shows a black screen with a white frame and corner marks on
  the projector. If all four edges are visible, there is no cropping.
- 🔌 **Cable diagnosis:** green ("device recognized") if EDID is readable,
  orange ("no DDC, generic modes") otherwise.
- ↩️ **Undo:** returns a broken image to the previous mode.
- 🔄 **Automatic mode:** when the projector is plugged in, the last known-good
  mode is applied automatically.
- 🖥️ **Two-screen support:** the main window always opens on the laptop's
  built-in display; if nothing happens for 5 seconds, the same button window
  also appears on the projector and can be controlled from there.
- 📦 Opens no console/cmd window and asks for no admin rights.

## Installation

### Quick start: single file (no install)

If you just want to use it, you don't need the source. Download
`ProjeksiyonAraci.exe` from the
**[Releases](https://github.com/balyiyen/projeksiyon-cozunurluk-araci/releases/latest)**
page and double-click. That's it.

- No install, no admin rights, no internet.
- The EXE carries the scripts inside; on first run it extracts them to
  `%LOCALAPPDATA%\projeksiyon\exe` and starts the tool without a console.
- Deleting the file is enough to remove it; it leaves no permanent change.

> **Windows warning:** the EXE is not digitally signed, so the first run may
> show the "Windows protected your PC" (SmartScreen) screen. Click
> **More info → Run anyway** to continue. The SHA256 digest is in the release
> notes if you want to verify the file. If you prefer the source, use the
> script-based install below.

### Install from source (optional)

1. Download the repo to a folder (e.g. `C:\Tools\projeksiyon-cozunurluk-araci`).
2. In PowerShell:

   ```powershell
   .\kurulum.ps1
   ```

   This creates a **Projeksiyon Ayari** desktop shortcut.

3. (Optional) To also install auto-start:

   ```powershell
   .\kurulum.ps1 -OtomatikBaslatma
   ```

   A hidden watcher then runs at login and applies the last used mode when a
   projector is connected.

You can uninstall by deleting the files; it makes no other system changes. To
remove auto-start, delete the shortcut in the `shell:startup` folder.

## Usage

1. Plug in the VGA cable, press `Win + P` → **Extend** or **Duplicate**.
2. Open the **Projeksiyon Ayari** desktop shortcut.
3. Read the current resolution on the "Mevcut" (current) row.
4. If there is cropping:
   - Start from the higher modes (the list is already sorted high to low).
   - Step through with `▲ Yukarı` (Up) / `▼ Aşağı` (Down) or use the presets.
   - Confirm with `Kenar Testi` (edge test) that all four edges are visible.
5. Start your presentation with `F5`.

If no image appears at all (very old 800×600 devices), press the
`1024 x 768` button or use `Geri Al` (Undo).

## Settings files

Personal settings live in your user folder and are not part of the repo:

- `%LOCALAPPDATA%\projeksiyon\otomatik.json` — auto-apply on/off and saved mode.
- `%LOCALAPPDATA%\projeksiyon\otomatik.log` — watcher log.
- `%LOCALAPPDATA%\projeksiyon\son-mod.txt` — last used mode.

To test the watcher without changing the display:

```powershell
powershell -File projeksiyon-otomatik.ps1 -TestNoApply
```

## Requirements

- Windows 10 / 11
- PowerShell 5.1 (ships with Windows)
- wscript.exe (ships with Windows)

## 🔒 Security and responsibility

- The scripts change the resolution of the **second display** via
  `ChangeDisplaySettingsEx`; they never touch your primary screen.
- Launchers use `-ExecutionPolicy Bypass` so unsigned local scripts can run.
  You can read and verify the source code.
- Auto-start is not installed by default; it is enabled explicitly with
  `-OtomatikBaslatma`.
- The software is provided "AS IS"; no liability is accepted for
  projector-hardware-specific behavior.

## 📄 License

MIT — see [LICENSE](LICENSE).

<p align="center"><img src="docs/ayrac.svg" alt="" width="360"></p>

<p align="center">
  <b>balyiyen</b> · <a href="https://t.me/yeb_dbm">Telegram</a> · <a href="https://github.com/balyiyen?tab=repositories">More tools</a>
</p>

<p align="center"><sub>Built with vibecoding.</sub></p>

<p align="center"><sub>Cover photo: Topkapı Palace Harem — <a href="https://commons.wikimedia.org/wiki/File:Topkapi_Palace_Harem_Interior_Rococo_Room.jpg">Emirrnk1</a>, <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA 4.0</a></sub></p>
