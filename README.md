# ReCoD4Mac — Native Apple Silicon (`arm64` + Metal) macOS Port

A native Apple Silicon (`arm64`) + Metal port of **Call of Duty 4: Modern Warfare (Multiplayer `1.7`)** forked from [DevZer0D4Y/ReCoD4](https://github.com), featuring a native macOS Cocoa GUI launcher, built-in **Bot Warfare** support, custom bot names, and full custom map (`usermaps`) compatibility—running cool and silent with zero Rosetta 2, Wine, or CrossOver overhead.

> **Disclaimer:** This repository and its releases contain **no copyrighted Activision game assets** (`.iwd` or `.ff` files). You must provide your own legally owned copy of *Call of Duty 4: Modern Warfare* (either the 2008 32-bit Mac version or the Windows PC version).

---

## Features

- **100% Native Apple Silicon (`arm64`) & Metal:** Runs directly on M1/M2/M3/M4 Macs at 60+ FPS with low power consumption and minimal heat, even in macOS Low Power Mode.
- **Native macOS GUI Launcher (`KisakCOD-MP-Launcher.app`):**
  - First-time folder picker supporting **both** 32-bit Mac `Call of Duty 4` installs (`Call of Duty 4 Data`) and Windows PC installs (`main/` + `zone/`).
  - Built-in **Bot Warfare** mod auto-installer with 350+ map waypoints.
  - Adjustable bot count (`0–17` bots) and a built-in **Custom Bot Names** editor (`botnames.txt`).
  - One-click access to `~/Documents/KisakCOD` for profiles, mods, and custom maps.
- **macOS & 64-Bit Gameplay Fixes:**
  - Native AppKit fullscreen windowing, Retina mouse scaling, and full Mac keyboard/console (`~` / `§`) support.
  - 64-bit `gclient_s` & `useList_t` pointer fixes for multi-bot matches, Domination/HQ triggers, and weapon/item pickups.
  - Working thrown grenades, flashbangs, stun grenades (including screen whiteout), C4, and grenade launchers.
  - Custom `usermaps` `.iwd` & FastFile loading alongside mods.

---

## Quick Start (Pre-Built Release)

1. Download **`KisakCOD-MP-macOS-arm64.zip`** from the [Releases](https://github.com) page and unzip it.
2. Move **`KisakCOD-MP-Launcher.app`** to your `Applications` folder (or Desktop).
3. **Bypass macOS Gatekeeper (first launch only):**
   - Because the app is ad-hoc signed, either **Right-click `KisakCOD-MP-Launcher.app` → Open**, or run once in Terminal:
     ```bash
     xattr -cr /Applications/KisakCOD-MP-Launcher.app
     ```
4. Open **`KisakCOD-MP-Launcher.app`**:
   - **Step 1:** Click **Choose Folder…** and select your existing *Call of Duty 4* folder (or `Call of Duty 4.app`) containing `main/` and `zone/`.
   - **Step 2:** Choose **Bot Warfare (Built-In)** or **Vanilla Multiplayer**, and set your preferred bot count (`0–17`).
   - **Step 3:** Customize your bot names (one per line) and click **Launch KisakCOD-MP**.

---

## Custom Maps (`usermaps`) & Mods

All user data, saves, mods, and custom maps are stored in:

```text
~/Documents/KisakCOD/
├── Mods/
│   └── BotWarfare/
├── players/
└── usermaps/
    └── <map_name>/
```

To add custom maps (such as MW2/MW3 port maps), place the map folder inside `~/Documents/KisakCOD/usermaps/`. If running with `BotWarfare`, symlink or copy the map's `.iwd` into `~/Documents/KisakCOD/Mods/BotWarfare/` so custom textures and loadscreens mount automatically.

---

## Building from Source (macOS `arm64`)

### Prerequisites
- Xcode Command Line Tools (`xcode-select --install`)
- CMake & Ninja (`brew install cmake ninja`)

### Compile Engine & Launcher
```bash
cmake -B build-mac -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build-mac --target kisakcod_mp_host -j
./ports/macos/build_macos_app.sh
```

The compiled app bundle will be generated at `build-mac/KisakCOD-MP-Launcher.app`.

---

## Credits

- **[DevZer0D4Y/ReCoD4](https://github.com/DevZer0D4Y/ReCoD4)** — Base decompilation and Apple/Metal backend.
- **[Bot Warfare](https://github.com/ineedbots/iw3_bot_warfare)** — Multiplayer bot AI and waypoint system.
