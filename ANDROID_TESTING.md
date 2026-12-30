# MYFT-Tamago — Android testing (Windows / Godot 4.7.2 stable)
The editable project is ready to import. This is **not an APK yet**. The build host verified both UI modes but cannot complete Android export without the SDK, compatible export templates, Java path and debug signing configuration.

## One-time setup on your PC
Follow Godot's [4.7 Android export guide](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html). Use the documentation matching your installed Godot version if it changes.
1. Install OpenJDK 17, and Android Studio (or the Android command-line SDK tools). In Android Studio's SDK Manager, install the SDK packages specified by the linked Godot guide for your version (4.7: platform tools 35.0.0+, build tools 35.0.1, API 35, latest command-line tools, CMake 3.10.2.4988404, NDK 28.1.13356709).
2. Open Godot. Under Editor > Manage Export Templates, install the exact templates matching your installed Godot version.
3. Under Editor > Editor Settings > Export > Android, set Java SDK Path to the JDK directory and Android SDK Path to your SDK directory (often %LOCALAPPDATA%\Android\Sdk). Set up the debug keystore if Godot reports it missing. Keep any signing keys private.
4. Open this project, then Project > Export. Two Android APK presets are already included.

## Presets
- **Android Phone Test:** normal gameplay, real device clock, no accelerated time buttons; provisional package ID com.myft.tamago. Choose Export Project and keep Export With Debug checked for this private test. This is NOT a signed production release for Google Play.
- **Android Developer Test:** accelerated clock controls enabled even on Android. Separate provisional package ID com.myft.tamago.test; the two installations can coexist and have separate saves. Great for quickly checking growth, retirement and overnight progression.
- Choose the output filename inside the build folder, or any local folder. No store account is needed to test a debug APK directly.

The project uses ARM64 and ARMv7 Android export presets, portrait orientation and GL Compatibility. The phone app name and package IDs are provisional; verify the final application ID before publication because it becomes the persistent identity for store updates. No release keystore, account credentials or player saves are included.

Install the debug APK on your own phone using your preferred private transfer or USB method and allow installation from the trusted source if prompted. Do not share signed production keys. To distribute through Google Play later, use an appropriately signed release AAB and follow the then-current Play requirements; this is outside the current test build.

## Physical device check
- Opens in portrait; bars, buttons and footer are readable on your device.
- Tap all care buttons, hatch, rename using the phone keyboard, access Journal.
- Drag to catch snacks and tap/press Jump in Buddy Hop; finish a round.
- Verify sound, mute persistence and that app backgrounding pauses the minigame.
- Return after app backgrounding and close/reopen to verify saves.
- Confirm time buttons exist only in the Developer Test APK.
- Use the Developer Test APK to test overnight, growth and retirement.
- Check app icon on the launcher; try at least one additional Android phone if available.

Official references:
- https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html
- https://docs.godotengine.org/en/4.7/classes/class_editorexportplatformandroid.html
