# MYFT-Tamago v0.7.0 visual development · Phase 2

Tap the dish to serve the existing meal, the bed to rest, and the door to choose a game. Only finishing a round earns Play credit. Tap a mess below 45 cleanliness or use Daily chores → Clean room at any time after hatching. Petting is visual feedback only. The upper shelves show bests and variants seen across the current Buddy and journal. The drawer previews rug and bedding colors without applying or saving them. Buddy stats shows needs and records. The book opens the journal and the gear opens settings.

After Godot 4.7.2 import, run `godot --headless -s tests/test_interactions.gd -- --release-ui` for the room flows. For synthetic touch, omit `--headless` and add `--resolution 360x800` before `-s`. Repeat at 360x640, 320x568 and 480x640. The release notes below describe earlier milestones.

# Bumble visual development · v0.7.0 candidate

This branch previews Bumble Family Sprite Pack v2 on the stable v0.6.4 game. Release metadata stays at v0.6.4 until approval. Existing Honey, Snow and Cocoa IDs 0, 1 and 2 use Golden, White and Brown respectively. Small, Medium and Adult use Baby, Adolescent and Adult. Liger and Dino retain their existing art.

The 288 supplied frames live in `assets/buddies/`. The source sheets, atlases, original documentation, previews, tools and unused matching candidates are under `art/bumble-v2/`. Godot ignores that directory. To rebuild in a scratch copy of that folder, run `bash tools/build.sh` with ImageMagick 7, Bash and Node installed. Review generated sprites against the supplied atlases before copying the Bumble PNGs into the runtime folder. The older Python placeholder generators predate this pack and must not overwrite the new frames.

At 360×640, Bumble uses a 96px room canvas with a (48, 93) foot anchor. Nearest-neighbor scaling is cached at stage changes so movement uses whole display pixels. The 1.5× scale preserves the requested proportions between stages. Eating, blinking and running use the suggested timing. Buddy Hop uses a ready pose at the start, follows actual airtime and holds landing for 100 ms. Snack Catch uses 300 ms success and 240 ms miss reactions. Both games use a 48px canvas with nearest filtering and unchanged collision geometry.

Run the three baseline suites below plus `godot --headless -s res://tests/test_bumble.gd` after import. The core dimension assertion now checks each species at its native resolution. The test results file below belongs to the stable baseline.

# MYFT-Tamago — v0.6.4
Save integrity, clock correction and interaction fixes • Godot 4.7.2 stable / GDScript


Former working title: MYFT Pocket Buddy. This is a small original MYFT virtual-pet game, not a recreation of any commercial pet device or its assets.

## Run on your computer
1. Clone the repository or extract the entire source ZIP.
2. Open Godot 4.7.2 stable with the GL Compatibility renderer. Use matching export templates. The 4.3 project feature flag is retained for compatibility.
3. In the Project Manager, select **Import**, browse to the extracted folder, select `project.godot`, then import and edit.
4. Press **F6** while main.tscn is open or **F5** to run the main project.
5. Use the mouse on desktop or tap the buttons on a touchscreen once exported.

No plugins, accounts, external services, downloads or dependencies are required to run the Godot project. Python/Pillow is only needed if you want to regenerate the placeholder art from its source.

## What's playable now
- One portrait, fixed, pixel-art room and one active Buddy. Bumble, Liger and Dino have distinct placeholder sprites and reactions; each wanders, eats, naps, plays and responds to Bond.
- Feed, Play, Rest and Clean buttons fill the corresponding need. Each counts once toward the current day's chores. A plus sign on a button indicates that chore is done. Play opens a choice of two minigames; finishing either round fills Happiness and counts toward the daily chore even with a score of zero. Rest remains an immediate stat refill with a brief nap animation, and the Buddy also sleeps automatically from 22:00 to 06:00.
- Four needs decay gradually (over roughly 1.5–1.8 days from full). A messy room appears at low cleanliness. Need values never go below zero; neglect cannot kill or permanently harm Bumble.
- Five visible Bond Hearts, starting at three. Complete all four chores in a day to gain one heart; a missed/incomplete day loses one heart. Repeated care on the same day never gains extra Bond. You can still perform every care action at zero Bond. Low Bond changes Bumble's idle behavior.
- Real elapsed time is calculated from the previous saved timestamp even while the app is closed. Prototype days are rolling 24-hour periods starting when that save is created, not calendar midnight resets.
- The **+24h test** button advances ONLY the saved simulation day by 24 hours; it does not alter the device clock. Use it to test daily chores, deterioration and recovery quickly. It intentionally permanently advances the current prototype save.
- Local JSON save, automatic saves after actions and periodically during play, a previous-save backup, and save format versioning. No network or permissions required for the gameplay itself.

## New in v0.6.4

- Save schema 5 is unchanged. The loader still checks the primary, temporary file and backup in that order. It preserves damaged bytes in a sibling file with a .corrupt- suffix before replacing them. Unsupported or unreadable primary data and unrecoverable saves block writes. If the save is protected, close the game and copy the entire user data folder before attempting recovery. Use a matching newer build for a future save. A displayed egg does not mean the original was deleted.
- Actions report success only after saving. On failure, retry after restoring writable storage. A failed round offers retry or discard until you close the game. Retry credits Play on the day the save succeeds. The journal asks again if retirement results change while the preview is open.
- Validation checks daily rewards, day history, frozen Bond, palettes and journal score totals. Earlier saves retain migration support, including pre-sound schema 5.
- The clock and sleep display follow device local time. Active progression uses monotonic seconds. Startup and resume grant only positive time beyond the saved timestamp. Active time advances that threshold during rollback to avoid double credit. After a large backward correction, offline credit may pause until the device catches up. A forward change while closed cannot be distinguished from real absence.
- Growth and retirement controls refresh in place. Long archive names fit beside their scores. Snack Catch retains the first touch until release or cancellation and ignores emulated mouse duplicates. Round timing, scoring and balance are unchanged.

## New in v0.6.3
- Buddy Hop now scrolls the ground left at the existing obstacle speed, with a slower (28%) looping landscape; pixel-aligned 2x drawing and mirrored joins avoid hard seams. Scroll derives from round simulation time so pauses and restarts are synchronized.
- Snack Catch's original apples render at 32×32 (2x source pixels, roughly 22px visible fruit), with field clipping. Collision, scoring, spawn rate, jump physics, sounds, room, and saves unchanged.
- No season cycling or other added mechanics.

## New in v0.6.2
- Both minigames now use the summer background and ground tiles from GrafxKid's CC0 Seasonal Platformer Tiles, drawn with nearest-neighbor filtering. Buddy Hop uses a bush sprite sized to its existing hit boxes. No scrolling, season cycling or other new mechanics.
- Snack Catch uses the approved 0.35-second apple crunch, separate from the existing Buddy Hop score sound; Buddy Hop uses the approved 0.34-second cute bounce jump. The volume of these two new effects is adjusted independently; the existing mute preference still governs all sounds.
- Preserve the entire seasonal sheet in assets/source for future work. See ASSET_SOURCES.md for provenance. No changes to saves, scoring, spawns, controls, care, or the room.

## New in v0.6.1
- Snack Catch now uses Mike's original GB Studio apple from his 64×16 Items.png sheet, isolated as the third 16×16 cell. The original sheet is preserved in assets/source/Items.png. The three existing snack colors are red, gold and green palette swaps, with transparency and nearest-neighbor drawing.
- No third-party asset packs included. Artwork supplied by Mike as his own work; palette changes for this game retain the original pixel silhouette.
- Snack hitboxes, spawn rate, scoring, sound effects, both minigames, save location and save format are unchanged.

## New in v0.6
- Thirteen short original chiptune effects for care, hatching, growth, retirement, jumping, scoring and round results. No background music. Sound toggle is persistent, and pausing the application stops currently playing sounds.
- The Journal shows global minigame personal bests; the release-mode room also displays them at the bottom. No scoring or gameplay formula changes.
- Original launcher icon and Android adaptive icon layers.
- Desktop debug builds keep +24h and +1h testing controls. Use `-- --release-ui` with the Godot executable to preview the normal release interface on desktop. Normal Android Phone Test APK has no time controls even when exported with debug signing; the separate Android Developer Test preset enables them. Release-like mode clears the old debug clock phase offset, not the Buddy's age or progress.
- Same save version 5; new sound preference defaults to On for existing saves. Current Buddy, history, collection, personal bests and age remain unchanged.
- Two private Android APK presets configured. See ANDROID_TESTING.md. An actual export attempt confirmed the preset but was blocked by the build environment's missing Android SDK, templates and debug keystore/Java setup. No APK produced; Windows setup and device verification remain outstanding.

## v0.5.1 patch
- Fix detached shadows when a Buddy changes direction: pre-baked mirrored sprite frames share an identical positive draw rectangle and ground anchor. Wider stage-appropriate shadows remain visible beneath larger sprites.
- Fix HUD meter overlap by using fixed-height pixel need meters without font-driven minimum sizes.
- Save version remains 5, fully compatible with v0.5 saves. No gameplay changes.
- 111 automated checks passed, including mirrored pixel comparison, ground alignment and HUD spacing; all 189 mirrored assets separately verified. Actual rendered appearance still needs desktop/device confirmation.

## New in v0.5 — artwork and palette swaps
Three base species, with three palettes each (nine equally likely collectible appearances). There are no new gameplay mechanics or species. Palettes are Honey/Snow/Cocoa for Bumble, Amber/Frost/Dusk for Liger, and Leaf/Ember/Tide for Dino. Eggs still randomly choose a species; the palette is also chosen uniformly. Palettes are permanent for that Buddy and stay with it in the Journal. The Journal counts unique retired species/palette pairs out of nine. Duplicates are still stored separately. All palettes share abilities, personalities, care and minigame difficulty.
- New original 32px GBC-inspired sprite sets: 27 species/palette/growth combinations and seven poses each, 189 frames in total. Small, Medium and Adult have stage-specific proportions and features. Room, minigames and Journal use the corresponding sprite set; minigame collision rules remain unchanged.
- The palette/contact sheet is included as `assets/buddy_palette_preview.png`. The sprites are a proposed artwork pass awaiting your visual approval, not production-approved final art.
- **Save migration:** v0.5 accepts v0.1–v0.4 saves, retaining age, care, Bond, scores and the archive. Earlier Buddies use palette 0 (Honey, Amber, Leaf, respectively) without re-rolling or resetting their progress. It writes version 5. Back up the old save before launching; older builds cannot read version 5.
- No additional minigames, leaderboards, currency, egg selection or other future expansion features.

## The complete raising cycle (from v0.4)
- Fresh games begin with a mystery egg. Tap **Hatch egg** to randomly reveal Bumble, Liger or Dino (equal odds), now with one of three palettes. The egg waits indefinitely without care loss. Hatching begins day 1. Existing saves keep their active Bumble.
- Growth depends on elapsed age: Small on days 1–4, Medium on days 5–9, Adult from day 10. The room sprite grows visibly between stages. Species differences are personality and appearance only; the care mechanics and minigame hit boxes remain the same.
- **Journal** opens the current Buddy and permanent retired collection. Set a nickname (up to 14 characters) in the current Buddy section and tap Save. Names are optional.
- **Retire Buddy** becomes available on day 14, with a confirmation screen. You may complete that day's chores first or keep caring indefinitely. Retiring stores the species, nickname, retirement day, score and five-category breakdown, then returns you to a mystery egg. Duplicate species are retained as separate entries. Global minigame bests are unchanged.
- **Care Score:** 100 possible points. Each of the four care categories earns up to 20: round(20 × days with that chore completed / tracked days). Completed chores count at most once per raising day. Bond contributes round(20 × final Bond / 100). If retiring on day 14, use the current day's chores and current Bond; after day 14 ends, freeze all five categories, including Bond, so extra days cannot improve or reduce the score. Missed days within the window count as zero for their incomplete chores. A full 14-day run with every chore and max Bond scores 100.
- **Legacy scores:** Earlier builds did not record daily care history. Preserve current age, needs, chores, and Bond; score the observed days from the upgrade onward (up to day 14), marking the record Legacy. If an existing Buddy is already beyond day 14, use one estimated snapshot of current chores and Bond rather than inventing the missing history. Brand-new raises always score the full eligible period.
- Nicknames, species, growth age, archived entries, daily scoring history and bests persist locally. No new currency, boosts, room decoration, or online features.
- No player saves are included. The Godot user-data folder remains unchanged across versions.

## Bedtime and offline behavior (from v0.3)
- **Automatic sleep:** 22:00–06:00 local device time (provisional fixed schedule). Bumble returns to bed, the room dims, the window shows stars, and the status says Sleeping. It wakes and wanders again at 06:00. Care and minigames are always accessible, including at night.
- Energy gains 12.5 points per hour asleep (up to 100) and decays 2.5 points per hour awake. Other needs decay as before. Automatic sleep does not complete the Rest chore or prevent neglected-day Bond loss; manual rest still completes the chore immediately.
- Offline intervals simulate daytime and nighttime energy in order, including long absences. Uses current device timezone offset for an elapsed interval; historical DST/timezone changes during that interval are approximated. Clock rollback cannot repeat elapsed time or reset daily chores.
- **+1h test:** advances the saved simulation by an hour, including the local clock shown in the header. Tap it until 22:00 to see bedtime, then eight more times to reach 06:00. Both test buttons permanently advance prototype time, never the device clock. The hour test shift persists through restart; it wraps after 24 increments. Days remain rolling 24-hour periods. These developer controls will not ship in v1.0.
- Lifecycle notifications save immediately when paused and reconcile offline time on resume. Active minigames pause rather than running in the background; closing the app still cancels unfinished rounds. Completed scores save immediately. Valid interrupted-write snapshots can be recovered if the primary is unreadable.

## Minigames (from v0.2)
- **Snack Catch:** Drag Bumble left and right in the playfield (mouse or touch). Catch falling snacks for points for 30 seconds; missed snacks do not end the game. Falling speed and frequency increase.
- **Buddy Hop:** Tap the playfield or Jump button, or press Space, to jump. Clear obstacles; the game ends upon hitting one. Speed and obstacle frequency gradually increase. The round is endless until a collision.
- Unlimited retries, separate local personal bests, and no penalty for low scores. Finishing a round is sufficient for the Play chore. Quitting a round does not grant a score or care credit. Replaying cannot farm Bond. No currency, shops or boosters.
- Play artwork remains intentionally temporary, using the existing Bumble sprite and simple pixel-styled scenery.

## Try this first
1. On a fresh save, hatch the egg first, then complete all four chores (finish a minigame for Play): Bond should rise from three hearts to four.
2. Repeat feed several times: Bond should not rise again.
3. Press +24h test: your chores reset; the previous completed day does not cost Bond.
4. Press +24h test again without completing the chores: lose a heart.
5. Skip several days: Bumble sulks. Perform all four chores to restore physical needs and begin rebuilding trust.
6. Close and reopen: the day, needs, completed chores, Bond and personal bests should persist.
7. Use +1h test to reach 22:00; verify the dimmed room and sleeping Buddy. Advance through 06:00 to verify Energy recovery and waking. Sleep never counts as a daily chore.
8. Click +24h test until day 5, then day 10 to verify Medium and Adult size. For a perfect score complete all four chores on each day before advancing.
9. On day 14, open Journal, enter a nickname, save it, then select Retire Buddy. Review the score and confirm retirement. Verify a new egg appears and the archived Buddy remains in the Journal.
10. Hatch the new egg and play a minigame. Verify the new species uses its own sprite, current care starts on day 1, and global high scores remain. Close and reopen to verify collection persistence.

To start fresh, close the game and use Godot's **Project > Open User Data Folder** menu, then remove `pocket_buddy_v01.json`, `pocket_buddy_v01.backup.json` and any `pocket_buddy_v01.tmp` if present. This deletes the current prototype Buddy's data. No save data is shipped with the ZIP.

## Approved v1.0 design — feature lock
- **Scope rule:** Finish first, expand second.
- **Target:** Android first; iOS optional. Offline, portrait phone-first UI, mouse support for desktop; Godot 4 / GDScript.
- **Art:** Game Boy Color-inspired pixel art where practical. Fixed furnished room. No exploration or room customization.
- **Daily commitment:** Five minutes or less; one daily visit should suffice for basic care. Players can spend more time voluntarily.
- **Care:** Hunger/food, happiness/play, energy/rest and cleanliness. Buddies sleep independently at night in the intended final version.
- **Bond:** Five visible Hearts, hidden underlying value. Missing days has recoverable emotional consequences, never death. No repeat-action farming.
- **Personalities:** Bumble is mischievous and easily offended; Liger is proud, playful and attention-seeking; Dino is enthusiastic, clumsy and food-obsessed. Same care code, distinct reactions. High Bond doesn't erase personality.
- **One active Buddy:** A random egg hatches as Bumble, Liger or Dino. Generic Small, Medium and Adult appearance stages; no need to invent named species at each stage.
- **14-day life cycle:** Day 1 hatch; days 1–4 Small; days 5–9 Medium; days 10–14 Adult. Once day 14 is reached, voluntary retirement to the Buddy Journal is eligible. Keep caring for your Buddy if desired.
- **Collection:** Retired Buddies are stored permanently with nicknames, species, care scores and raising history; duplicates allowed. Then hatch another random egg.
- **Care Score:** 100 points, with 20 each for feeding, cleanliness, rest, play and Bond. First 14 days only; extra visits or keeping an adult longer cannot inflate its score. The formula and freeze boundary are documented in New in v0.4.
- **Play:** Two small minigames in the final v1.0 target.
- **Excluded:** Multiplayer, accounts, ads, microtransactions, combat, breeding, equipment, online trading, elaborate economy or room customization.

### Milestones
1. **v0.1 (complete):** Room and Bumble, movement, basic care, visible Bond, saves, accelerated test clock.
2. **v0.2 (complete):** Snack Catch and Buddy Hop, local personal bests, play chore integration.
3. **v0.3 (complete):** Offline progression, persistence, lifecycle notifications, automatic nighttime sleep.
4. **v0.4 (complete):** Random hatching, 14-day growth, Liger and Dino, retirement, Care Score, Buddy Journal.
5. **v0.5 (this package):** Artwork, growth sprites and nine collectible palette variants.
6. **v0.6:** Sound, interface polish, icon, release UI, Android test presets.
7. **v1.0:** Physical Android testing, any necessary fixes, then signed delivery.

### Expansion backlog (not part of v1.0)
Colored eggs representing future species pools, rare variants, growth/day boosters earned from minigames, decorating/furniture, extra minigames and species. Only revisit once the agreed base game is finished.

## Developer notes
- `main.tscn` / `scripts/main.gd`: portrait controls and gameplay interactions.
- `scripts/care_state.gd`: independent deterministic time, needs, daily rewards and Bond simulation.
- `scripts/life.gd`: species, palette, growth, scoring, retirement and journal data.
- `scripts/buddy_art.gd`: palette names and stage/pose asset lookup.
- `scripts/journal_screen.gd`: nickname entry, archive pages, score details and retirement confirmation.
- `scripts/persistence.gd`: local save, recovery and version data.
- `scripts/room.gd`: original room and Bumble animation presentation.
- `scripts/play_state.gd`: minigame mechanics and scoring.
- `scripts/play_screen.gd`: menu, game field, controls and result screens.
- `assets/`: original pixel PNGs and optional Pillow generators (`make_art.py` generates the new sets). No MYFT production art was modified or reused.
- `tests/test_prototype.gd`: automated simulation, persistence and running-scene smoke tests. The suite uses a separate test save path and removes it afterward.

After opening the project once (or importing assets from the command line), run the tests from the project folder:

```shell
godot --headless --path . --editor --import --quit
godot --headless --path . -s res://tests/test_prototype.gd
godot --headless --path . -s res://tests/test_regression.gd
```

Release mode test:

```shell
godot --headless --path . -s res://tests/test_release_ui.gd -- --release-ui
```

The Godot executable may be named differently on Windows; use its actual path.

## Android delivery
This ZIP is the editable Godot source project, **not an APK**. Portrait and GL compatibility settings are configured; Android export presets are included, but the templates, SDK, signing, on-device testing and actual APK export must be completed on the developer PC (see ANDROID_TESTING.md). A desktop import works without Android tooling.

## Validation and limitations
Godot 4.7.2 stable on Linux passed headless import, startup, 131 core checks, 6 release UI checks and 44 regression checks (181 total). See TEST_RESULTS.txt. The v0.6.3 baseline had 131 core and 6 release UI checks. Counts in older release sections describe those releases only. Headless tests use synthetic input and lifecycle notifications. Physical Android touch, rendering, suspension, resume and installation remain unverified.
