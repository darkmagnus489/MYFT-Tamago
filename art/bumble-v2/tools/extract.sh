#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
mkdir -p sprites atlases
poses=(idle blink happy eat sleep back side hop catch_ready catch_success catch_miss run)
stages=(small medium adult)
motionposes=(run_contact run_stride eat_bite eat_chew)
extract() {
 local src="$1" col="$2" row="$3" scale="$4" h="$5" out="$6"
 magick "$src" -crop "362x362+$((col*362))+$((row*362))" +repage \
    -channel A -threshold 50% +channel -filter point -resize "${scale}x${scale}!" \
    -trim +repage -background none -gravity south -extent "64x${h}" \
    -gravity north -extent 64x64 PNG32:"$out"
 magick "$out" -flop PNG32:"${out%.png}_left.png"
}
for stage in "${stages[@]}"; do
  case "$stage" in small) scale=46;; medium) scale=53;; adult) scale=60;; esac
  src="source/golden_${stage}_atlas_original.png"
  for i in "${!poses[@]}"; do
    pose="${poses[$i]}"
    h=62
    [[ "$pose" != hop ]] || h=55
    [[ "$pose" != run ]] || h=59
    extract "$src" "$((i%4))" "$((i/4))" "$scale" "$h" "sprites/bumble_0_${stage}_${pose}.png"
  done
done
for row in "${!stages[@]}"; do
  stage="${stages[$row]}"
  canonical_height=$(magick "sprites/bumble_0_${stage}_eat.png" -trim +repage -format '%h' info:)
  source_height=$(magick source/golden_motion_atlas_original.png -crop "362x362+724+$((row*362))" +repage -channel A -threshold 50% +channel -trim +repage -format '%h' info:)
  scale=$(((362*canonical_height+source_height/2)/source_height))
  echo "$stage motion scale $scale; canonical eat height $canonical_height"
  for col in "${!motionposes[@]}"; do
    pose="${motionposes[$col]}"
    h=62
    [[ "$pose" != run_stride ]] || h=59
    extract source/golden_motion_atlas_original.png "$col" "$row" "$scale" "$h" "sprites/bumble_0_${stage}_${pose}.png"
  done
done
