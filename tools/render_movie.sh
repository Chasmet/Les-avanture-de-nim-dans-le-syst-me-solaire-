#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
FPS="${FPS:-24}"
mkdir -p render
"$GODOT" --headless --editor --import --quit
"$GODOT" --rendering-method gl_compatibility --audio-driver Dummy --disable-vsync --write-movie "$PWD/render/nim-film.avi" --fixed-fps "$FPS" --quit-after "$((306*FPS))" -- --start=0 --end=306
ffmpeg -y -i render/nim-film.avi -i assets/mix.ogg -map 0:v:0 -map 1:a:0 -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -t 306 -movflags +faststart render/Nim-Le-Phare-des-Etoiles-V2.mp4
