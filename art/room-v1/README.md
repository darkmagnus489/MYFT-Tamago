# MYFT-Tamago — Modular room artwork pack v1

Approved cozy room composition, separated into art layers for the planned v0.7.0 visual overhaul.

## Runtime assets

- **Two room foregrounds (336×280):** day/sunlit and neutral/no direct sunbeams. The four glass panes have true transparent apertures; curtains, wood frame and crossbars are solid.
- **Seven 64×60 interchangeable outdoor views:** faithful original daytime view plus a six-view weather/day-night set (clear, rain, snow, in daylight and nighttime).
- **Default rug (198×96):** a transparent independent cosmetic sprite.
- **Default pet bed (78×62):** a transparent independent bed-skin sprite, preserving the approved animal-bed style. Future awards can change its bedding/fabric visually by replacing this whole texture with a matched same-size skin. The cushion is not an independently exported sub-layer in this pack.
- Built-in empty trophy shelf with suggested anchor positions for future trophy sprites.
- Future door hotspot defined in the manifest.

## Integration

Use the manifest's explicit artwork-space positions and layer ordering. This artwork canvas is 336×280; the existing room viewport may differ. Scale the room as a coordinated set using nearest-neighbor filtering and preserve the physical game mechanics. Keep viewport/pet collision sizes unchanged, and test visual fit.

The window view sits behind the room foreground at (146,36), including hidden regions under curtains/crossbars. For the default day state, use window_original_day.png with room_day_foreground.png. For rain/snow, use the neutral foreground to avoid visible sunbeams. For night, optionally apply a cooler/darker modulate to indoor sprites and foreground only (not the already-dark exterior view). Our proof previews do this visually; timings and tint values are not final.

The rug and bed are independent fixed-extent texture nodes. Later reward designs can replace these without rebuilding the room. The trophy shelf is intentionally empty; no reward or unlock logic is included. The door is a suggested future hit target, not an already implemented exit. No changes to existing reward systems, saves, progression, care mechanics or minigame navigation are approved by this art pack alone.

All weather views are static local artwork. Do not request location permissions, access another app, query a weather service, create network dependencies or implement a weather engine as part of this art import. Real-world weather is a parked idea, not an approved feature.

## Source and verification

The source directory holds the high-resolution art sheets. Build with Node.js and ImageMagick 7: `node tools/build.mjs`. Exact window-pane raster spans are retained in the build script. Reference assets include the opaque original day/neutral foregrounds and the aperture mask. Layer previews are not runtime textures. Verification checks native dimensions, alpha holes, backgrounds and exact reconstruction of the default window.

No Godot code, Git branches, physical devices or weather API connections were modified or tested in producing this pack.
