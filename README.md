# Luen Snbx Engine
- A lightweight 3D engine written completely from scratch using Lua(Doesn't use C++ or graphics libraries such as OpenGL) instead it uses its own own rendering logic with Cairo for drawing.
- also its pronounced Luen Sandbox Engine...!
- runs completely on on your CPU's single thread so might struggle on low end CPUs
  
**IMPORTANT!** This project only runs on Linux or on windows if you are willing to deal with WSL(haven't tested on windows)
## Features

- **Custom 3D Rendering** – A 3D renderer implemented in Lua, using perspective projection.
- **Player Movement** – Move around the world using WASD and jump using Space.
- **Camera Controls** – Rotate the camera using the mouse and adjust zoom using I and O.
- **Physics and Collisions** – Gravity and collision handling for boxes, spheres, and the player.
- **Creator Panel** – Spawn cubes and spheres directly into the world.
- **Spatial Audio** – Sound volume and stereo panning change based on the player's distance and position relative to the sound source.
![Luen Snbx Engine](assets/Untitled.jpg)
![Luen Snbx Engine](assets/brikfall.gif)
![Luen Snbx Engine](assets/spawntest.gif)

(The clips above are from v26.12.0. The appimage for this version hasn't been published yet!)

## Installation

### Requirements

- Linux
- Lua 5.4
- GTK 3
- LGI (Lua bindings for GTK and GStreamer)
- Cairo
- GStreamer

### 1. Install dependencies

**Arch Linux / CachyOS / Endeavour OS / Other Arch based distros**

```bash
sudo pacman -S lua54 lua54-lgi gtk3 cairo gstreamer gst-plugins-base gst-plugins-good
```

**Ubuntu / Debian / Mint / Other Debian based distros**

```bash
sudo apt install lua5.4 lua-lgi gir1.2-gtk-3.0 gir1.2-glib-2.0 gir1.2-gstreamer-1.0 gstreamer1.0-plugins-base gstreamer1.0-plugins-good libcairo2
```

### 2. Clone the repository

```bash
git clone https://github.com/Spacebarky/Luen-Snbx-Engine
cd Luen-Snbx-Engine
```

### 3. Run the engine

```bash
lua5.4 main.lua
```
### Nix OS

as of december 13 2026 running the raw lua script on nix os fails due to a known issue with the lgi library(Glib GObject boolean error.) Until this is patched in the stable NixOS branch AppImage is the only way to run Luen Snbx Engine.

1.Download the Luen Snbx Engine AppImage.

2.Make it executable

```bash
chmod +x Luen_Snbx_Engine-x86_64.appimage
```

3. Install the required runtime dependencies and enter a Nix shell
```bash
nix-shell -p appimage-run gtk3 glib pango harfbuzz gobject-introspection libffi cairo fontconfig freetype gst_all_1.gstreamer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good
```
4. Set the required library paths
```bash
export LD_LIBRARY_PATH="$(nix eval --impure --raw --expr 'let pkgs = import <nixpkgs> {}; in pkgs.lib.makeLibraryPath [ pkgs.gobject-introspection pkgs.libffi pkgs.glib pkgs.gtk3 pkgs.pango pkgs.harfbuzz pkgs.cairo pkgs.fontconfig pkgs.freetype pkgs.gst_all_1.gstreamer pkgs.gst_all_1.gst-plugins-base pkgs.gst_all_1.gst-plugins-good ]')${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

export GI_TYPELIB_PATH="$(nix eval --impure --raw --expr 'let pkgs = import <nixpkgs> {}; in pkgs.lib.makeSearchPath "lib/girepository-1.0" [ pkgs.gobject-introspection pkgs.glib pkgs.gtk3 pkgs.pango pkgs.gst_all_1.gstreamer pkgs.gst_all_1.gst-plugins-base pkgs.gst_all_1.gst-plugins-good ]')${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"


```

5. Run the AppImage
```bash
appimage-run ./Luen_Snbx_Engine-x86_64.appimage
```
**It took 4 days to figure out how to run Luen on Nix os😭💔**

**Note:** Windows has not been tested. Running through WSL may require additional GUI configuration.

## Project Status
This project was created as an experiment to see what's possible with Lua in 3D.

It is currently considered feature-complete for its original goal. Further major development is not actively planned, but expect small updates and improvements here and there!

Contributions are welcome, so feel free to fork the repository and experiment with it yourself!
