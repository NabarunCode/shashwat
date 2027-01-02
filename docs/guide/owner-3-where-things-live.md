# Owner 3. Where things live

This page tells you where everything belonging to Shashwat is kept. It gives only names of
places. Our repository is public, so keys, passwords, private addresses and the names of testers
must never be written here.

*The repository, or repo, is the folder on GitHub that holds the whole project.*

## Accounts and services
| What | Where |
|---|---|
| The code, the documents and this manual | GitHub `NabarunCode/shashwat`, branch `main` (public, D67) |
| Play Console | The Google account made for the app, with the developer name "Shashwat App" (D6, D12, D14) |
| The upload key, which proves to Google that a build is ours | A private folder on your PC, and two secrets in the GitHub repository, `ANDROID_KEYSTORE_BASE64` and `ANDROID_STORE_PASSWORD` (D13). Google keeps the final signing key, so a lost upload key can be replaced in Play Console. |
| The recordings | Cloudflare R2, a storage service, in the private bucket `shashwat-audio`. A small free program, called a Worker, hands them to the app (D42). We use only the free plan. The administrator key is on your PC. |
| The files we worked with while making the recordings | A private dataset on Hugging Face |
| The privacy policy | Inside the app, and on a web page that is linked in Play Console |
| Corrections from readers | The mailbox of the email address shown in the app, under About the texts |

## In the repository
| Folder or file | What you will find there |
|---|---|
| `docs/GUIDE.md`, `docs/guide/` | This manual |
| `docs/DECISIONS.md` | Every decision with its reason |
| `docs/STATUS.md` | What is live, what is being worked on and what is finished |
| `docs/DESIGN.md` | The exact sizes, colours and layouts of the screens |
| `docs/architecture/` | How the app works inside, written for people who review the code |
| `docs/CHANGELOG.md` | The release notes of every build |
| `data/gita.json` | All verses and translations |
| `assets/` | The pictures, the fonts and the times of the spoken words |
| `lib/` | The code of the app |
| `test/` | The automatic tests. `test/goldens/` holds the approved pictures of the screens |
| `cloudflare/audio-worker/` | The small program that hands the recordings to the app |
| `store/` | The texts for our page on Google Play, and the privacy policy |
| `tools/` | Scripts for the recordings, pictures, uploads, icon, fonts, reviews and this manual |

## The code of the app, file by file
You need this only if you want to look something up in the code, or show someone where to start.

| Part | Files in `lib/` |
|---|---|
| Start-up, colours | `main.dart`, `app.dart`, `theme.dart` |
| Screens | `screens/`: welcome, simple_home, full_home, read (Chapters, chapter page, Favourites), verse, eighteen_days (the card, day pages, all days, the end), feelings, settings, advanced, about_texts, privacy |
| What is remembered | `state/app_state.dart`, `state/scope.dart` |
| Texts and picks | `data/`: verse_library, verse_text, models, daily_verses, eighteen_days (the 90 verses and 18 introductions), festivals, region, chapter_notes, card_images, mural_images |
| Listen | `audio/`: listen_controller, audio_store, media_session (the phone's player), player_art, word_times, device_checks, audio_config |
| Search, share, reminder, updates | `search/`, `share/`, `reminder/`, `update/` |
| Parts of screens | `widgets/` |
| Words on screen, three languages | `l10n/app_en.arb`, `app_hi.arb`, `app_bn.arb` |

## The limits behind Listen
These numbers help when recordings do not arrive and someone has to find out why.

| What | The limit |
|---|---|
| How long the app waits for a recording | 25 seconds for each file. It gets up to 3 files at the same time and tries each one 3 times. |
| How long it waits for its first list of recordings | 4 seconds. After that it continues without the list. |
| How often it gets a new list | At most once a day, or when a page needs a recording that the list does not have |
| How it checks a recording | It compares the size and a checksum, which is a kind of fingerprint of the file. A damaged file is deleted and downloaded again. |
| How it finds recordings that have changed | It compares the checksums of the saved files with the list, when the app opens and when a new list arrives. Changed files are replaced on Wi-Fi, or on mobile data when allowed (D107). |
| Which list an app version reads | Its own, for good: codes 45 to 49 `manifest.json`, code 50 and later `manifest-2.json` (D112). If a new phone cannot find its own list, it uses the older one until it can. |
| How long it waits for a changed recording before it plays the old one | 5 seconds |
| How many requests the free server allows | 100,000 a day for all readers together. The count starts again at 5:30 AM, India time. |
| How far the clock of a phone may be wrong | 3 days. A phone with a date further off gets no recordings. |
| When the app warns that the volume is low | Below 15% |

## What the phone saves
These are the values the app remembers, with the names they have in the code
(`state/app_state.dart`).

| Group | Names |
|---|---|
| Choices | `mode`, `language`, `theme`, `text_step`, `translation_mode`, `reading_path`, `today_each_day`, `full_sanskrit`, `show_roman` |
| Listen | `mobile_data`, `mobile_note_seen`, `sanskrit_voice`, `bed_on`, `bed_volume`, `listen_continuously`, `listen_on_reset` (the one-time switch-on of D99 has run), `listened_count` |
| Reminder | `reminder_on`, `reminder_minutes` |
| Reading | `last_verse`, `favourites`, `read_verses`, `active_days`, `first_launch`, `simple_day` |
| The Gita in 18 days | `days18_on` (its button shows on the home screen), `days18_read` (verses of it read since the start), `days18_wheel` (days the wheel has already shown) |
| Seen once | `opens`, `swipe_hint_seen`, `hints_seen`, `full_view_tip` (the Full view tip is still to come), `wheel_seen_full`, `wheel_seen_wisdom`, `festival_closed` (the day whose festival card was closed) |
| Test builds only | `reveal_all` |

The recordings are kept in the app's own folder, together with the list of all recordings
(`manifest-2.json`) and a note of which ones are on the phone (`local.json`). Android's backup is
switched off for this app, so nothing of this is copied to a Google account.
