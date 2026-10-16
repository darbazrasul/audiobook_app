# Folio — Flutter audiobook player

An offline-first audiobook app built with **BLoC**, **Dio**, **just_audio** and
**audio_service**. It ships with a local catalog of eight public-domain
LibriVox audiobooks and streams (or downloads) the real recordings from the
Internet Archive.

## Features

- **Library home** – greeting, *Continue listening* with progress, featured
  carousel, category filter and a cover grid. Pull to refresh.
- **Book details** – blurred-cover header, metadata, resume point, expandable
  description, chapter list, save (heart) and download controls.
- **Player** – background playback with lock-screen / notification controls,
  headset buttons, seek bar with buffered track, ±skip (configurable),
  previous/next chapter, 0.5×–3× speed, sleep timer (minutes or end of chapter),
  chapter sheet. Mini player above the tab bar on every screen.
- **Progress** – saved every 5 s and on pause / chapter change; resumes with a
  2-second rewind; books are marked finished at the end.
- **Search** – debounced search-as-you-type by title, author or narrator, with
  category filters. Older requests are cancelled so results never arrive out
  of order.
- **Offline downloads** – per chapter or whole book via Dio, with progress,
  cancel, delete, storage usage. Downloaded chapters play from disk.
- **Library tab** – Listening history, Saved books, Downloads.
- **Settings** – theme (system/light/dark), default speed, skip intervals,
  storage management.

## Tech stack

| Concern | Choice |
|---|---|
| State management | `flutter_bloc` 9 (Bloc + Cubit), `bloc_concurrency`, `stream_transform` |
| Networking | `dio` 5 with a `LocalApiInterceptor` that serves `assets/api/*.json` |
| Audio | `just_audio` 0.10 + `audio_service` 0.18 + `audio_session` |
| Local storage | `hive_ce` (no code generation; JSON values) |
| Navigation | `go_router` 17 with `StatefulShellRoute.indexedStack` |
| DI | `get_it` |
| Tests | `flutter_test`, `bloc_test`, `mocktail` |

## Getting started

Requirements: Flutter 3.32 or newer (tested against the 3.47 stable APIs).

```bash
cd audiobook_app
dart run tool/setup_platforms.dart   # creates android/ + ios/ and adds the audio config
flutter pub get
flutter run
```

`tool/setup_platforms.dart` runs `flutter create` for Android and iOS (only if
those folders are missing) and then patches:

- **AndroidManifest.xml** – `INTERNET`, `WAKE_LOCK`, `FOREGROUND_SERVICE`,
  `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `POST_NOTIFICATIONS`, plus the
  `audio_service` `<service>` and `<receiver>`.
- **MainActivity** – extends `AudioServiceActivity`.
- **Info.plist** – `UIBackgroundModes` → `audio`.

Prefer doing it by hand? See *Manual platform setup* below.

## Architecture

Feature-first clean architecture. Each feature has `domain` (entities and
contracts), `data` (Dio / Hive / audio implementations) and `presentation`
(blocs and widgets). Repositories never throw; they return
`Result<T>` (`Ok` / `Err(Failure)`), and blocs pattern-match on it.

```
lib/
├── main.dart / bootstrap.dart      Hive, audio session, AudioService, DI, runApp
├── app/                            MaterialApp.router, go_router, shell scaffold
├── core/
│   ├── network/                    Dio factory, LocalApiInterceptor, endpoints
│   ├── error/ result/              Failure hierarchy, Result<T>
│   ├── storage/                    Hive box registry
│   ├── di/                         get_it registrations
│   ├── theme/ widgets/ utils/      design system, shared widgets, formatters
│   └── bloc/                       BlocObserver, event transformers
└── features/
    ├── catalog/     books & categories: remote + cache data sources,
    │                CatalogBloc, SearchBloc, BookDetailsCubit, pages
    ├── player/      AudioPlayerService contract, AudiobookAudioHandler
    │                (just_audio + audio_service), PlayerBloc, player UI
    ├── downloads/   DownloadRepository (Dio download), DownloadsBloc
    ├── progress/    ListeningProgress, ProgressRepository, ProgressCubit
    ├── favorites/   FavoritesRepository, FavoritesCubit
    ├── library/     Listening / Saved / Downloads tabs
    └── settings/    AppSettings, SettingsRepository, SettingsCubit
```

**Data flow:** `Widget → Bloc event → Repository → Dio (LocalApiInterceptor
or real API) / Hive → Result → Bloc state → Widget`.

**Audio flow:** `PlayerBloc` sends commands to `AudioPlayerService`. The
handler drives `just_audio`, publishes `PlaybackState` to the OS through
`audio_service`, and streams snapshots, positions and durations back to the
bloc. The bloc never imports `just_audio`, so it is unit-tested with a fake
engine.

### Local data, real API later

All catalog calls go through Dio:

```
GET /books?q=&category=&featured=&page=&limit=
GET /books/{id}
GET /categories
```

By default `LocalApiInterceptor` answers them from `assets/api/books.json` and
`assets/api/categories.json` (with simulated latency, pagination and 404s).
To use a real backend that returns the same shapes:

```bash
flutter run --dart-define=USE_LOCAL_API=false --dart-define=API_BASE_URL=https://api.example.com/v1
```

Nothing else changes. The last good catalog is cached in Hive, so the app
still opens offline.

## Tests

```bash
flutter test
```

- `LocalApiInterceptor` routing, filtering, pagination and 404s
- `CatalogRepositoryImpl` caching and offline fallback
- `SearchBloc` debounce, cancellation, empty and error states
- `PlayerBloc` resume logic, downloaded-file playback, snapshot mirroring,
  finish detection and sleep timer (with a fake audio engine)

## Content

The catalog includes the first four sections of eight LibriVox recordings
(public domain, read by volunteers, hosted by the Internet Archive). Audio
URLs point to the Internet Archive's 64 kbps MP3s. Add more books or chapters
by editing `assets/api/books.json`. Covers are original typographic designs
generated by `tool/generate_covers.py`.

## Manual platform setup

If you'd rather not run the script:

1. `flutter create --project-name audiobook_app --org com.example --platforms android,ios .`
2. In `android/app/src/main/AndroidManifest.xml`, add
   `xmlns:tools="http://schemas.android.com/tools"` to `<manifest>`, these
   permissions inside `<manifest>`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   <uses-permission android:name="android.permission.WAKE_LOCK"/>
   <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
   <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
   <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
   ```
   and inside `<application>`:
   ```xml
   <service android:name="com.ryanheise.audioservice.AudioService"
       android:foregroundServiceType="mediaPlayback"
       android:exported="true" tools:ignore="Instantiatable">
     <intent-filter>
       <action android:name="android.media.browse.MediaBrowserService" />
     </intent-filter>
   </service>
   <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
       android:exported="true" tools:ignore="Instantiatable">
     <intent-filter>
       <action android:name="android.intent.action.MEDIA_BUTTON" />
     </intent-filter>
   </receiver>
   ```
3. Change `MainActivity.kt` to:
   ```kotlin
   import com.ryanheise.audioservice.AudioServiceActivity

   class MainActivity : AudioServiceActivity()
   ```
4. In `ios/Runner/Info.plist` add:
   ```xml
   <key>UIBackgroundModes</key>
   <array>
     <string>audio</string>
   </array>
   ```

## Troubleshooting

- **No sound / "couldn't be played"** – the recordings stream from
  archive.org; check the device's connection, or download the chapter first.
- **No notification on Android 13+** – allow notifications for the app in
  system settings.
- **`ForegroundServiceStartNotAllowedException` when resuming from the
  background on Android 12+** – a known Android restriction; see the
  audio_service README (set `androidStopForegroundOnPause: false` and
  `androidNotificationOngoing: false` in `bootstrap.dart` to avoid it).
