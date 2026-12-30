# Modular room

In a desktop debug build press F6 to cycle clear day, clear night, rain day, rain night, snow day, snow night and automatic. The console prints each selection. This only overrides scenery and light. Sleep and care still follow local time. Release UI disables the shortcut.

The supplied source files, reference images, original manifest and offline tools live under art/room-v1, excluded from Godot import. Run generation tools in a scratch copy and review output before copying runtime images into assets/room. The original day view is retained as a reference.

Use 336×280 artwork coordinates in scripts/room.gd. Keep replacement rug and bed textures at 198×96 and 78×62 with the same padding. Use bottom-center alignment at TROPHY_ANCHORS before drawing the rug. New windows should fill 64×60 and share the aperture. Reserve direct sunlight for clear_day. Use the door's native rectangle conversion for additional exit buttons and route signals through the host's navigation guards.

Run godot --headless -s tests/test_room.gd for layout, routing and lighting checks. Run godot -s tests/test_room.gd with a graphical display for the additional synthetic touchscreen check. Run godot --headless -s tests/test_release_ui.gd -- --release-ui for release restrictions.
