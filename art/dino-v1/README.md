# MYFT-Tamago — Dino family sprite pack v1

Dino retains the original squat green, coral or blue body, contrasting dorsal plates, dark spots, pale belly and short tail. Variant identities are based on the project's existing Buddy palette definitions: 0 Leaf, 1 Ember, 2 Tide. Stage IDs remain small, medium and adult. This art package is intended to follow the established Bumble and Liger animation contract.

## Contents
- 288 transparent individual PNG frames: 3 stages × 3 variants × 16 poses × 2 directions, 64×64 each.
- 18 transparent 256×256 atlases with 4×4 pose cells.
- 48 distinct right-facing Leaf base frames. Twelve food-related frames were replaced with anatomically corrected seated poses: two hind feet on the ground, two forepaws holding a cookie.
- Ember and Tide use matching alpha masks and aligned palette swaps; food is kept golden.
- 4 source sheets, extraction metadata, manifest, reproducible Node.js/ImageMagick scripts, visual contact sheet and preview.
- No separate matching-game assets or new game mechanics.

## Atlas row-major layout
| Row | Column 0 | Column 1 | Column 2 | Column 3 |
|---|---|---|---|---|
| 0 | idle | blink | happy | eat |
| 1 | sleep | back | side | hop |
| 2 | catch_ready | catch_success | catch_miss | run |
| 3 | run_contact | run_stride | eat_bite | eat_chew |

Individual file names: dino_{0|1|2}_{small|medium|adult}_{pose}.png; mirrored versions use _left before .png. The shared nominal anchor is (32,62) on a 64×64 canvas, with hop and running visual offsets matching the earlier packs. Idle artwork heights are 35, 42 and 50 pixels. Extraction uses 50% alpha threshold and nearest-neighbor scaling, and each palette variant matches its original geometric mask.

## Build and verify
- Build: bash tools/build.sh (Node.js and ImageMagick 7)
- Verify: node tools/verify.mjs

## Integration guidance and limitations
Use nearest-neighbor texture filtering and the existing shared sprite-rendering pipeline. Keep the nominal display size, collision bounds, physics, control timing, scoring, care, progression, variant IDs and save format authoritative. Inspect Snack Catch pose bounds at extreme positions: if needed, use a rendering-only adjustment similar to Liger's. Source sheets, tools and review images should remain outside Godot's runtime import path. Animation timing is provisional; independent visual QA should confirm exactly four limbs, consistent body anatomy throughout movement, seated eating transitions, palette edges, and no unintended overflow. Verify existing regression tests and physical Android behavior separately. No repository or game implementation was modified or tested here.
