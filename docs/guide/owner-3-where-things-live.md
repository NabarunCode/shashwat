# Owner 3. Where things live

Names only. This repo is public: no keys, passwords, addresses or tester
names, ever.

## Accounts and services
| What | Where |
|---|---|
| Code, docs, this manual | GitHub `NabarunCode/shashwat`, branch `main` (public, D67) |
| Play Console | The app's own Google account, developer "Shashwat App" (D6, D12, D14) |
| Upload key, which signs builds | A private folder on your PC, and GitHub's repository secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_STORE_PASSWORD` (D13). Google holds the final signing key; a lost upload key can be reset in Play Console. |
| Audio files | Cloudflare R2, private bucket `shashwat-audio`, behind a free Worker (D42). Free plan only. Its admin key is on your PC. |
| Audio work files | A private Hugging Face dataset |
| Privacy policy | In the app, and a hosted page linked in Play Console |
| Corrections from readers | The email shown in About the texts |

## In the repo
| Folder or file | What |
|---|---|
| `docs/GUIDE.md`, `docs/guide/` | This manual |
| `docs/DECISIONS.md` | Every decision and its reason |
| `docs/STATUS.md` | What is live, in progress and done |
| `docs/DESIGN.md` | Exact sizes, colours and layouts |
| `docs/architecture/` | How it works, for reviewers |
| `docs/CHANGELOG.md` | What's new, per build |
| `data/gita.json` | All texts |
| `assets/` | Pictures, fonts, word timings |
| `lib/` | The app |
| `test/` | Tests; `test/goldens/` the approved pictures of screens |
| `cloudflare/audio-worker/` | The small program in front of the audio |
| `store/` | Play listing texts and the privacy policy |
| `tools/` | Scripts: audio, pictures, upload, icon, fonts, review, this manual |

## The app's code, file by file
| Part | Files in `lib/` |
|---|---|
| Start-up, colours | `main.dart`, `app.dart`, `theme.dart` |
| Screens | `screens/`: welcome, simple_home, full_home, read (Chapters, chapter page, Favourites), verse, feelings, settings, advanced, about_texts, privacy |
| What is remembered | `state/app_state.dart`, `state/scope.dart` |
| Texts and picks | `data/`: verse_library, verse_text, models, daily_verses, chapter_notes, card_images, mural_images |
| Listen | `audio/`: listen_controller, audio_store, media_session (the phone's player), player_art, word_times, device_checks, audio_config |
| Search, share, reminder, updates | `search/`, `share/`, `reminder/`, `update/` |
| Parts of screens | `widgets/` |
| Words on screen, three languages | `l10n/app_en.arb`, `app_hi.arb`, `app_bn.arb` |

## Numbers behind Listen
For when something goes wrong.

| | |
|---|---|
| Wait for a file | 25 seconds each, 3 files at a time, 3 tries |
| Wait for the first file list | 4 seconds, then it goes on without |
| File list refreshed | At most once a day, or when a page needs a file it lacks |
| Every file checked | By size and checksum; a damaged one is thrown away and fetched again |
| Requests allowed | 100,000 a day for all readers; resets 5:30 AM India time |
| A request is valid for | 3 days either side of the phone's clock, so a phone with a wrong date gets no audio |
| Low volume note | Below 15% |

## What the phone saves
Values the app keeps, by their name in the code (`state/app_state.dart`).

| Group | Names |
|---|---|
| Choices | `mode`, `language`, `theme`, `text_step`, `translation_mode`, `reading_path`, `today_each_day`, `full_sanskrit`, `show_roman` |
| Listen | `mobile_data`, `mobile_note_seen`, `sanskrit_voice`, `bed_on`, `bed_volume` |
| Reminder | `reminder_on`, `reminder_minutes` |
| Reading | `last_verse`, `favourites`, `read_verses`, `active_days`, `first_launch`, `simple_day` |
| Seen once | `opens`, `swipe_hint_seen`, `hints_seen`, `wheel_seen_full`, `wheel_seen_wisdom` |
| Test builds only | `reveal_all` |

Audio sits beside them in the app's own folder, with the file list
(`manifest.json`) and a record of what is there (`local.json`). Android's
backup is switched off.
