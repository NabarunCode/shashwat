# Lesson 2. Map of the app

**You will learn:** every screen in the app, how to reach it, and where the Back
button takes you.

The app has two views, and you choose one of them when you first open it.
**Simple view** has a single reading screen. **Full view** has a bar at the
bottom with three sections. The two maps below show how the screens connect. An
arrow means that you can go from one screen to the next, and the words on it say
what to tap.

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

In Simple view, every verse opens on the home screen. When you choose a verse
from a chapter, from your Favourites or from a search, the list closes and the
home screen shows that verse.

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

The bar at the bottom of the screen has three sections: **Daily verse**, **Read**
and **Feelings**. The bar stays with you when you open a chapter, your Favourites
or a verse. If you tap one of the sections there, the page closes and the app
takes you to that section. You will not see the bar in Settings or on the pages
that open from Settings. On a tablet held sideways, the bar is at the left edge.

## Settings, in both views

```mermaid
flowchart LR
  S["Settings"] --> A["Advanced"]
  S --> T["About the texts"]
  S --> P["Privacy policy"]
```

## Where the Back button takes you
The arrow at the top left of a page and your phone's own Back button or gesture
do the same thing.

| The screen you are on | Where Back takes you |
|---|---|
| The home screen in Simple view | It closes the app. |
| Daily verse in Full view | It closes the app. |
| Read or Feelings in Full view | To Daily verse. |
| A chapter's page, or Favourites | To the list of chapters. In Full view this is the Read section. |
| A chapter's page that you opened from the chapter wheel | To Daily verse, where the wheel is. |
| A verse page in Full view | To the page from which you opened the verse. |
| Settings | To the screen you were on before. |
| Advanced, About the texts, or Privacy policy | To Settings. |
| The list of languages | It closes the list, and you stay on the same screen. |

## The buttons at the top of every verse
<img src="img/simple-parts.jpg" width="300" alt="A verse in Simple view, with each part numbered">

Every verse screen has the same top row in both views. It shows the name
**Shashwat** (1) and three round buttons.

| Button | What it does | Lesson |
|---|---|---|
| Language (2) | Opens a list in which you can choose English, Hindi or Bengali | [Lesson 8](08-languages-and-translations.md) |
| A+ (3), shown as अ+ in Hindi and অ+ in Bengali | Makes the text one size larger, and shows the size you are using | [Lesson 9](09-text-size-and-comfort.md) |
| Settings (4) | Opens the Settings page | [Lesson 19](19-settings.md) |

On the home screens you will find today's date below the name. On a verse page in
Full view there is a Back arrow beside the name instead.

## Try this
In Full view, tap Read, open any chapter, and tap a verse. Now press Back three
times. You will pass through the chapter's page and the list of chapters, and
arrive at Daily verse. If you press Back once more, the app closes.
