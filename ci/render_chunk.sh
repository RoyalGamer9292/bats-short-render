#!/usr/bin/env bash
# Our own chunk renderer. Usage: render_chunk.sh <scene_dir> <start> <end> <fine|quick>
# Renders one frame range with the downloaded skill, then encodes the PNGs
# into a small x264 segment so artifacts stay far under the storage quota
# (1140 fine PNGs would be ~1-2 GB; segments are ~100 MB total).
set -euo pipefail
scene=$(cd "$1" && pwd); start=$2; end=$3; quality=$4
skill=${SKILL_DIR:?SKILL_DIR not set}

list=$(seq -s, "$start" "$end")
log=$(mktemp)
"$skill/scripts/draw.sh" near "$scene" "$list" "$quality" | tee "$log"
out_rel=$(sed -n 's/^Ready in //p' "$log" | tail -1)
frames_dir="$scene/$out_rel/frames"
count=$((end - start + 1))
found=$(ls "$frames_dir"/f*.png | wc -l)
[ "$found" -eq "$count" ] || { echo "Expected $count frames, got $found"; exit 1; }

mkdir -p segment seq
i=0
for f in $(seq "$start" "$end"); do
  printf -v name 'seq/%06d.png' "$i"
  cp "$frames_dir/f$f.png" "$name"
  i=$((i + 1))
done
cp "$frames_dir/f$start.png" "segment/proof-$(printf %04d "$start").png"

# System ffmpeg (has libx264); the skill's private ffmpeg is used by draw.sh.
# crf 12 here, crf 14 at assemble: the double encode loss is negligible.
printf -v seg 'segment/segment-%04d.mp4' "$start"
/usr/bin/ffmpeg -y -nostdin -v error -framerate 30 -i 'seq/%06d.png' \
  -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' \
  -c:v libx264 -preset fast -crf 12 -g 100000 -sc_threshold 0 \
  -colorspace bt709 -color_trc bt709 -color_primaries bt709 "$seg"
ls -lh segment/
