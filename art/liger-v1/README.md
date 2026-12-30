# MYFT-Tamago — Liger family sprite pack v1

Approved Liger design: orange striped feline, rounded brown ears, fluffy cream cheeks and paws, blue bandana. This production art pack follows the same animation contract as Bumble v2.

## Contents
- 288 individual transparent 64×64 PNGs: 3 ages × 3 colors × 16 poses × 2 directions.
- 18 transparent 256×256 atlases, each arranged 4×4 in the same pose-cell order as Bumble.
- 48 distinct Golden drawings (all right-facing poses for each age), with exact left mirrors.
- Frost and Twilight palette variants retain the Golden frames' alpha, dimensions, bandana and visible cookie props.
- The generated clean original atlases, extraction metadata, manifest, reproducible Node.js/ImageMagick build and verification scripts.
- Review-only contact sheet and preview image. No new matching-game assets or functionality were separately generated; existing poses can be reserved later.

## Variant and stage identifiers
0 = Golden; 1 = Frost; 2 = Twilight. Existing variant IDs remain stable.
small = Baby; medium = Adolescent; adult = Adult.
File format: liger_{0|1|2}_{small|medium|adult}_{pose}.png, with _left before the extension for left-facing images.

## Atlas row-major layout
| Row | Column 0 | Column 1 | Column 2 | Column 3 |
|---|---|---|---|---|
| 0 | idle | blink | happy | eat |
| 1 | sleep | back | side | hop |
| 2 | catch_ready | catch_success | catch_miss | run |
| 3 | run_contact | run_stride | eat_bite | eat_chew |

The nominal artwork anchor is (32,62) on each shared 64×64 canvas. Visual hop and run offsets match Bumble. All forms are consistently scaled within their age; idle art heights are approximately 35/42/50 px (adult width is capped at 60 px to protect the long tail and extended running poses). Right poses are independent originals, while left poses are mirrored. Motion timing in the manifest is provisional.

## Integration
Use nearest-neighbor sampling; explicitly preserve display size, collision bounds, motion rules, gameplay, scoring, care, progression, existing variant IDs and save behavior. Use the same room/sprite/minigame animation framework as Bumble. Retain the source atlases and tools outside the gameplay runtime asset directory. The pixel-level checks do not replace independent visual audit or physical Android testing.

Build: `bash tools/build.sh` (ImageMagick 7 and Node.js).
Verify: `node tools/verify.mjs`.

The previously approved labeled concept artwork is saved separately in Library. No game code, repository branch, physical device or gameplay state was changed or verified by this art pack.
