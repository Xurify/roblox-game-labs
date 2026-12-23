#!/usr/bin/env bash
# Joins the pictures of a clip run: bash lab/clip.sh <name of the run>. Writes mockups/9-clip.mp4 and 9-clip.gif.
G="$(cd "$(dirname "$0")/.." && pwd)"; O="$G/../../lab/out/$1"; M="$G/mockups"
mkdir -p "$M"
ffmpeg -v error -y -framerate 24 -stream_loop 1 -i "$O/f%03d.jpg" -vf "scale=1600:-2:flags=lanczos" \
  -c:v libx264 -crf 22 -preset slow -pix_fmt yuv420p -movflags +faststart "$M/9-clip.mp4"
ffmpeg -v error -y -framerate 24 -i "$O/f%03d.jpg" \
  -vf "fps=16,scale=960:-2:flags=lanczos,split[a][b];[a]palettegen=max_colors=200:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
  "$M/9-clip.gif"
ls -la "$M"/9-clip.*
