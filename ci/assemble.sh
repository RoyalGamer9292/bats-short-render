#!/usr/bin/env bash
# Our own assembler. Usage: assemble.sh <scene_dir> <expected_frames>
# Runs the skill's full build once (lint/scout/caption checks + audio mix),
# then joins the chunk segments and muxes the mix with system ffmpeg/x264.
set -euo pipefail
scene=$(cd "$1" && pwd); expected=$2
skill=${SKILL_DIR:?SKILL_DIR not set}

"$skill/scripts/build.sh" "$scene"
test -s "$scene/.build/mix.wav"

ls segments/segment-*.mp4 | sort > concat.txt
wc -l concat.txt
sed -i "s|^|file '$PWD/|; s|\$|'|" concat.txt
cat concat.txt

mkdir -p final
/usr/bin/ffmpeg -y -nostdin -v error -f concat -safe 0 -i concat.txt \
  -i "$scene/.build/mix.wav" -map 0:v -map 1:a \
  -c:v libx264 -preset fast -crf 14 \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 \
  -c:a aac -b:a 256k -ar 48000 -movflags +faststart final/short.mp4

probe=$(/usr/bin/ffprobe -v error -count_frames -select_streams v:0 \
  -show_entries stream=width,height,r_frame_rate,nb_read_frames \
  -of csv=p=0 final/short.mp4)
echo "video stream: $probe (expected $expected frames at 30/1)"
echo "$probe" | grep -q ",$expected\$" || { echo "FRAME COUNT MISMATCH"; exit 1; }
/usr/bin/ffprobe -v error -show_entries stream=codec_type,sample_rate,channels \
  -of csv=p=0 final/short.mp4
ls -lh final/
