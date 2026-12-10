# How Shashwat works: design notes for reviewers

One short note per flow. Each says what happens, draws it, and explains why
it is built that way, with the decision numbers from `docs/DECISIONS.md`.
No secrets live in these notes or anywhere in the repo: keys are named, never
shown.

| Note | Read it to understand |
|---|---|
| [app-architecture.md](app-architecture.md) | How the app is put together: start-up, screens, state, settings, offline |
| [content-and-data.md](content-and-data.md) | Where every verse and translation comes from, licences, review status |
| [listen.md](listen.md) | Listen audio end to end: render, loudness gate, upload, Worker, R2, phone cache (written by the Listen build, arrives with PR #34) |
| [`cloudflare/audio-worker/README.md`](../../cloudflare/audio-worker/README.md) | The Cloudflare Worker and private R2 bucket: free-tier limits, keys, deploy (PR #34) |
| [picture-cards.md](picture-cards.md) | How the 108 cards and 90 chapter murals are made and picked |
| [release-pipeline.md](release-pipeline.md) | From a merged change to testers' phones: build, sign, version, notes |
| [ui-guard.md](ui-guard.md) | How an approved design is protected from accidental change |

Related: the screen-by-screen UI spec is [`docs/DESIGN.md`](../DESIGN.md);
the audio loudness tools are described in `tools/audio/README.md`.

Written 10 Dec 2026 from the code on `main`. When a flow changes, update its
note in the same pull request.
