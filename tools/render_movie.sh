#!/usr/bin/env bash
# Full film export. Launch from a machine with a graphical Godot installation.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FPS="${FPS:-24}"
mkdir -p render
"$GODOT" --headless --editor --import --quit
"$GODOT" --rendering-method gl_compatibility --disable-vsync --write-movie "$PWD/render/nim-original.avi" --fixed-fps "$FPS" --quit-after "$((309*FPS))"
ffmpeg -y -i render/nim-original.avi -i assets/score.ogg -map 0:v:0 -map 1:a:0 -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -af volume=8dB -t 309 -movflags +faststart render/Nim-Systeme-Solaire.mp4
