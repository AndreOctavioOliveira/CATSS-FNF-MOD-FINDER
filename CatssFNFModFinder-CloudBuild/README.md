# Catss FNF Mod Finder

Starter project for Windows 10/11 (64-bit) and Android.

## Requirements
- Flutter stable SDK
- Android toolchain for APK builds
- Visual Studio with the "Desktop development with C++" workload for Windows builds

## Run
```bash
flutter pub get
flutter run
```

## Build
```bash
flutter build apk --release
flutter build windows --release
```

## Current status
This is the first functional UI prototype. It includes responsive navigation, search, category filters, favorites, and a mod details dialog. The displayed mods are sample entries; live GameBanana/Game Jolt/itch.io/GitHub search and in-app downloads are the next development stage. Source-specific API access and download permissions will be respected.

## Build both platforms in GitHub (no Flutter installation on your PC)

1. Create a repository on GitHub.
2. Upload the contents of this project ZIP to the repository (the `.github/workflows/build.yml` file must be included at the repository root).
3. Open the repository's **Actions** tab.
4. Select **Build Catss FNF Mod Finder**, click **Run workflow**, and wait for both jobs to finish.
5. Open the completed workflow run and download the two artifacts:
   - `Catss-FNF-Mod-Finder-Android-APK`
   - `Catss-FNF-Mod-Finder-Windows-x64`

The Windows artifact is a ZIP containing the app executable and its required runtime files. Extract the whole ZIP before launching the EXE. The Android artifact is an APK; Android may ask you to allow installation from your browser or file manager.

This workflow builds the current prototype. Live source integrations and real mod downloads are not implemented yet.
