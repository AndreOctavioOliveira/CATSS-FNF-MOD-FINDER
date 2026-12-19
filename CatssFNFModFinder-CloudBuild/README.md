# Catss FNF Mod Finder 0.2

Cross-platform Flutter app for discovering Friday Night Funkin' mods.

## What's new
- Live search connectors for GameBanana, GitHub, itch.io, and a best-effort public Game Jolt web search.
- Results show the originating platform and open the original listing.
- Direct download when a direct archive URL is available (GameBanana file endpoint or GitHub repository ZIP).
- Downloads are saved in the app's documents directory under `CatssDownloads`.
- Green NovaFlare-inspired interface, responsive layout, favorites, source filters, loading and empty states.

## Important source limitations
- GameBanana uses its public API v11. Search results and downloadable files depend on what the API exposes for each mod.
- GitHub uses the public repository search API. GitHub search has rate limits for unauthenticated requests.
- itch.io results are read from its public search page; its documented API is primarily for account-owned games and does not provide a general public catalogue search endpoint.
- Game Jolt's documented Game API does not provide a public catalogue search endpoint, so the app uses a best-effort public web-search connector. It may return no results if the site or search engine changes its markup or blocks requests.
- itch.io and Game Jolt downloads normally need to be completed on the original project page; the app does not bypass creator restrictions, login requirements, or platform protections.
- Not every item hosted on these sites is an FNF mod. Check the listing details before downloading.

## Build
```bash
flutter pub get
flutter run
flutter build apk --release
flutter build windows --release
```

## Cloud build without installing Flutter locally
Upload the files from this update ZIP into the existing GitHub repository, replacing the previous files. Keep the repository layout exactly as shown in the ZIP, including `.github/workflows/main.yml`. The workflow runs on pushes to `main` and can also be started manually from Actions. It analyzes the code, then builds an Android APK and Windows x64 ZIP.
