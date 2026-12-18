# App architecture

Flutter app (D2), package `in.shashwat.gita` (D11), about 10,000 lines of
Dart in `lib/`. Android only for now; the same code can become an iPhone app.

## The shape

```
main.dart
  ├─ AppState.load()      settings + progress from SharedPreferences
  ├─ VerseLibrary.load()  data/gita.json from the app bundle
  └─ ShashwatApp (app.dart)
        AppScope (state, library, update service) ─ shared to every screen
        ├─ Welcome (first launch: Simple or Full, language)
        ├─ Simple home ─────────────┐
        └─ Full home                │  verse screen, Settings, About the texts
             ├─ Verse of the day    │  (pushed on top of Full home; Simple
             │                      │   view shows a picked verse on its home)
             ├─ Read ── chapters ── verse lists ── verse screen
             └─ Feelings
```

| Folder | Holds |
|---|---|
| `lib/screens/` | one file per screen (Welcome, Simple home, Full home tabs, Read, verse, Feelings, Settings, About the texts) |
| `lib/widgets/` | shared parts: Sanskrit line-breaking, picture card, chapter wheel, weekly rhythm, swipe, hints, pinch-to-resize |
| `lib/state/` | `AppState` (a `ChangeNotifier`) and `AppScope`, which hands it to screens |
| `lib/data/` | verse models, the library loader, picture and mural lookup |
| `lib/l10n/` | all UI words in English, Hindi and Bengali (ARB files) |
| `lib/update/` | the "new version is ready" banner (D19) |
| `lib/audio/` | Listen: download, checksum, cache, playback, lock-screen controls (D42, D47) |
| `lib/reminder/` | the daily reminder (D59) |
| `lib/share/` | share a verse as a picture (D60) |
| `assets/` | fonts, the 108 picture cards, the 90 chapter murals |

## State and settings

Everything the app remembers lives in `SharedPreferences` on the phone:
view (Simple or Full), language, translation mode, text size step, last
verse read, favourites, verses read, active days, theme, reading path,
"always show full Sanskrit", roman letters on or off, which tips were seen,
and how many times the app was opened. There is no account and no server
copy (the promise).

`AppState` is one object for the whole app. Screens read it through
`AppScope` and rebuild when it changes. That is enough for an app this size
and keeps the code easy to follow; no state-management package is used.

## Offline by design

- All text (700 verses, three scripts, three languages) ships inside the app
  in `data/gita.json`, about 5 MB. Reading never needs a network.
- Pictures ship inside the app (about 10 MB of WebP).
- Audio is the one exception: it downloads on first Listen and then stays on
  the phone (see [listen.md](listen.md), D31, D42).

## What the app talks to

| Talks to | When | Why |
|---|---|---|
| Google Play (in-app updates) | on opening, Play build only | to show "a new version is ready" (D19) |
| Android's share sheet | only when the reader taps Share | hands over the verse picture (D60) |
| Shashwat audio Worker | only when Listen needs a file | audio download (D42) |
| Nothing else | never | no analytics, no crash reporting, no ads, no Firebase |

Before Listen, the release build had no internet permission at all. With
Listen it asks for internet and network state, used only for audio.

## Packages

`material_ui`, `shared_preferences`, `intl`, `flutter_localizations`,
`in_app_update`; for Listen `just_audio`, `audio_service`, `audio_session`,
`crypto`, `path_provider`; `package_info_plus` (version in Settings);
`flutter_local_notifications`, `timezone`, `flutter_timezone` (reminder);
`share_plus` (share). Fonts (Gotu, Hind, Hind Siliguri) are bundled under the SIL
Open Font Licence; `google_fonts` is never used because it downloads at
runtime. The app ships on Google Play only (D66), so Google libraries
such as `in_app_update` are fine.

## Why it is built this way

- **One bundled JSON, not a database.** The text is read-only and small, so
  loading it once at start-up is simpler and fast enough. SQLite, from the
  early plan, was not needed.
- **Two views, one app.** Simple and Full share the same state and verse
  data, so switching never loses a place or a favourite (D21).
- **Meaning first.** Every screen and list shows the translation before the
  Sanskrit, and the Sanskrit is folded to one line, never hidden (D18, D21).
