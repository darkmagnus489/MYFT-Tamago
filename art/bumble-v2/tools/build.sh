#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
bash tools/extract.sh
node tools/recolor.mjs
poses=(idle blink happy eat sleep back side hop catch_ready catch_success catch_miss run run_contact run_stride eat_bite eat_chew)
for stage in small medium adult; do
 for variant in 0 1 2; do
  for dir in right left; do
   args=()
   for pose in "${poses[@]}"; do
    f="sprites/bumble_${variant}_${stage}_${pose}"
    [[ "$dir" != left ]] || f="${f}_left"
    args+=("${f}.png")
   done
   magick montage "${args[@]}" -tile 4x4 -geometry 64x64+0+0 -background none PNG32:"atlases/bumble_${variant}_${stage}_${dir}.png"
  done
 done
done
