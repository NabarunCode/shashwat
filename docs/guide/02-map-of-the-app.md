# Lesson 2. Map of the app

**You will learn:** every screen, how to reach it, and where Back takes you.

## Simple view

```mermaid
flowchart TD
  H["Home: one verse"] -->|Chapters| C["Chapters: search, path, favourites, 18 chapters"]
  H -->|round button| L["Language list"]
  H -->|round button| S["Settings"]
  H -->|Full view| F["Full view"]
  C -->|Favourites| FV["Favourites"]
  C -->|a chapter| CP["Chapter page: its verses"]
  C -->|a search result| H
  FV -->|a verse| H
  CP -->|a verse| H
```

Simple view has one reading screen. Any verse you pick, from any list, opens
there and the lists close behind it.

## Full view

```mermaid
flowchart TD
  D["Daily verse"] --- R["Read: chapters"] --- E["Feelings"]
  D -->|Read the full passage| V["Verse page"]
  D -->|chapter wheel| CP["Chapter page"]
  R -->|Continue card or search result| V
  R -->|a chapter| CP
  R -->|Favourites| FV["Favourites"]
  CP -->|a verse| V
  FV -->|a verse| V
  E -->|a feeling| V
  D -->|round button| S["Settings"]
  V -->|round button| S
```

The bar at the bottom has three tabs: **Daily verse, Read, Feelings**. It
stays on chapter pages, Favourites and verse pages. Tapping a tab there closes
the page and takes you to that tab. The bar is not on Settings and the pages
inside it.

## Settings, in both views

```mermaid
flowchart LR
  S["Settings"] --> A["Advanced"]
  S --> T["About the texts"]
  S --> P["Privacy policy"]
```

## Where Back goes
The arrow at the top left and the phone's own Back do the same thing.

| You are on | Back goes to |
|---|---|
| Simple home | Leaves the app |
| Full view, Daily verse | Leaves the app |
| Full view, Read or Feelings | Daily verse |
| A chapter page or Favourites | Chapters (Simple) or the Read tab (Full) |
| Chapter page opened from the wheel | Daily verse |
| A verse page (Full) | The page you opened it from |
| Settings | The page you were on |
| Advanced, About the texts, Privacy policy | Settings |
| The language list | Closes the list |

## The buttons at the top
<img src="img/simple-parts.jpg" width="300" alt="Simple view with numbered parts">

On every verse screen, in both views, the header is the same: **Shashwat**
(1), then three round buttons.

| Button | What it does | Lesson |
|---|---|---|
| Language (2) | Opens a list: English, हिन्दी, বাংলা | [8](08-languages-and-translations.md) |
| A+ (3), अ+ or অ+ | Makes the text bigger; shows the size now | [9](09-text-size-and-comfort.md) |
| Settings (4) | Opens Settings | [19](19-settings.md) |

Under the name is today's date on the home screens. A verse page has a Back
arrow instead.

## Try this
In Full view open Read, then a chapter, then a verse. Press Back three times:
chapter page, Read, Daily verse. One more leaves the app.
