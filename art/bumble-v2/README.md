# MYFT-Tamago — Bumble family sprite pack v2
Art pass for the planned v0.7.0 visual overhaul, not an integrated game release.
Based on the approved Bumble Bunny Pixel Art Style Guide and adult sprite pack v1.

## Contents
- **288** transparent 64×64 RGBA individual frames: 3 growth stages × 3 coat variants × 16 poses × 2 directions.
- **18** transparent 256×256 texture atlases: 4 columns × 4 rows, 64×64 cells.
- 12 original adult poses plus 4 additional motion frames, now delivered for every age and color.
- A reserved matching-game candidate set: 12 icons and an atlas; these are optional future art only.
- Four high-resolution generated source sheets, a reusable palette-conversion tool, rebuild scripts, manifest, and static/animated previews.

## Naming
`bumble_{0|1|2}_{small|medium|adult}_{pose}.png`; append `_left` before extension for mirrored orientation.
0 = Golden; 1 = White; 2 = Brown.
small = Baby; medium = Adolescent; adult = Adult.
The existing seven core pose filenames remain compatible. Ground art feet are placed at the common nominal (32,62) anchor; elevated hop and run frames are deliberate visual offsets.

## Atlas order (row-major)
| Row | Column 0 | Column 1 | Column 2 | Column 3 |
|---|---|---|---|---|
| 0 | idle | blink | happy | eat |
| 1 | sleep | back | side | hop |
| 2 | catch_ready | catch_success | catch_miss | run |
| 3 | run_contact | run_stride | eat_bite | eat_chew |

The first 3 rows retain the v1 adult atlas arrangement; a fourth row extends the atlas to 256×256.
The original adult base pixel data is preserved. Younger sprites have different proportions and actual artwork heights of 35 and 42 px at idle, versus the adult's 52 px; all still share the exact 64×64 frame.

## Presentation integration
- Use nearest-neighbor filtering and explicit sprite display size/anchor in Godot. The previous sprites were 32×32; do not unintentionally double their displayed sizes.
- The manifest includes suggested idle/blink, running and eating sequences, a hop sequence, and Snack Catch state-to-pose mappings. The running contact frame is a compact landing pose; the cycle and visual timing are a draft for playtesting, not final motion tuning.
- Keep simulation timers, collision dimensions, movement speeds, scoring, saves and progression untouched.
- Adjust loop speed and transition only after previewing in the actual minigames.
- Matching game candidates are speculative reserved art, not approval to implement another minigame.

## Rebuild
From the package root on a system with ImageMagick 7, Node.js and Bash, run `bash tools/build.sh`.
Extraction crops the source sheets, thresholds alpha, uses point sampling, and aligns the resulting art on transparent 64×64 canvases. The white and brown palette ramps and food-object protection rules are in `tools/recolor.mjs`. Matching candidates and previews are delivered separately and need not be rebuilt to integrate the sprite files.

No game code was changed or committed; no APK/device tests have been performed.
