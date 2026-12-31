# MYFT-Tamago 0.7.0-rc1 · Private Android playtest

Use the signed **Android Phone Test** release APK, version code 11, package `com.myft.tamago`. It uses the real device clock. The separate Developer Test preset is excluded from this build. Godot 4.7.2 stable, matching release template, OpenJDK 21 and Android Build Tools 36.0.0 produced the APK. Minimum API 24 (Android 7), target API 36, ARM64 and ARMv7, portrait, GL Compatibility.

## Install without losing a save

1. Prefer a clean test device. This build uses a new private playtest certificate. Android requires the same package and signer for an in-place update. Save format and package ID are unchanged. If a different signer blocks installation, **do not uninstall or clear storage** on a phone containing a valued save. Use a separate device or obtain a build signed by the original signer.
2. Transfer MYFT-Tamago-v0.7.0-rc1.apk to the phone. Open it in Files and allow installation from that source if prompted. Tap Install, then turn that permission off again. Alternatively use `adb install -r MYFT-Tamago-v0.7.0-rc1.apk` with an authorized device.
3. Open MYFT-Tamago. A new player should see Begin, then Hatch egg. A compatible returning save should resume automatically. Keep the same installation throughout the 15-day playtest. Future updates must retain the playtest signer and increase the version code.

## Physical device checklist

- Check Honey Bumble under the launcher mask, startup logo, portrait layout, cutouts, status bar and gesture areas. Android controls the system splash and may omit the branding image. No minimum splash wait is configured.
- Hatch, rename using the keyboard, open Journal, check food, bed, cleaning and both games. Verify no accelerated clock or weather preview controls.
- Drag and switch fingers in Snack Catch. Tap to jump in Buddy Hop. Background the game mid-round and confirm it pauses and resumes. Check scoring and personal bests.
- Mute, restart and check sound settings. Return after an offline interval and overnight. Check sleep, growth, care, retirement and journal retention over the playtest.
- Record phone model, Android version, time, steps and screenshots for any unexpected behavior.

For rebuilds use the matching Godot Android release template with the Phone Test preset and external signing credentials. Keep signing material outside version control and distribution archives.
