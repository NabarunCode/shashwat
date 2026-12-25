# Owner 1. Why the app is the way it is

This page is for Nabarun. It explains the reasons behind the choices we made, grouped
by subject, so that you can recall them months from now. The number in brackets, such as
D66, is the entry in [DECISIONS.md](../DECISIONS.md) where you will find the full story.
Where a later decision replaced an earlier one, this page describes only what is true
today.

## The promise
- **The app is free forever.** It has no advertisements, no account and no tracking, you
  can read without the internet, and nothing in it is ever locked. The promise is printed
  in Settings so that readers can hold us to it.
- **We publish only on Google Play** (D66). After the launch we may accept tips through
  Google Play, and they will unlock nothing. The "Buy me a coffee" link stays out of the
  app.
- **The name is a single word that means "eternal"** (D1). We chose Shashwat because it
  was free on Google Play and in the trademark check. The technical name of the app,
  `in.shashwat.gita`, can never be changed (D11).

## Two views with one design (lessons 1 to 3)
- **There are only two views** (D44). At one time the app had three different screens for
  a verse, and each behaved in its own way. Now a verse that you open in Simple view
  stays in Simple view.
- **The views differ only in the features they show** (D46, D55, D56). Simple view is not
  "for elders", and Full view is not "for experts". Both have the same text size, the
  same top of the page and the same feel. Automatic tests compare the two, element by
  element (D57).
- **Switching the view keeps your verse** (D78), because losing your place felt like a
  mistake in the app.
- **The link to the other view is below Listen on every verse** (D71). Before that, a
  reader in the Read section could get to Simple view only through Settings.
- **The Back button returns to the Daily verse before it closes the app** (D87). It used
  to close the app straight from the list of chapters.
- **The bar at the bottom is on every reading page in Full view** (D52), because a page
  without it left the reader with nowhere to go.

## The verse screen (lessons 4 to 6)
- **The meaning comes first, and the Sanskrit is folded to one line** (D18). Most readers
  come for the meaning, but the Sanskrit is never hidden completely. The switch between
  translations stays below the meaning (D64).
- **No button repeats what is already on the screen** (D55). That is why "Read the verse"
  and "Today" were removed.
- **Previous, Listen and Next share one row** (D73), so that the verse gets as much room as
  possible. The bar slides away while you read for the same reason.
- **When the text is very large, the picture disappears and the links move down** (D68),
  because the text matters most.
- **The side margins are 20 units wide** (D72). We tried narrower ones and kept these.
- **The buttons at the top are round, 56 units across, and have no captions** (D25). You
  looked at them again on 19 December and kept them.
- **The next verse slides over the old one like a sheet of paper** (D81). It does not
  darken (D79), and there is no effect of a folding page, because that would have made the
  movement stutter. If you swipe several times quickly, every swipe counts (D54).
- **"Krishna said:" has a line of its own** in both views (D83).
- **Verses that form one sentence share a page** (D10, D29), because half a sentence makes
  no sense alone.
- **A verse counts as read after 8 seconds** (D23), so that the reader does not have to
  press a button.
- **The verse of the day is chosen by hand and makes sense alone** (D48). It is the same for
  everyone, so that a family can talk about it (D75), and Simple view opens on it each new
  day (D76). We never choose a verse that shames, threatens or makes light of grief when it
  is read alone (D88).

## Reading (lessons 7 to 10)
- **New readers start on the Wisdom path** (D9, D45). It leaves out the battle scenes and the
  lists of warriors. You expected it to be the most popular choice after Simple view.
- **Each chapter has two lines in the list** (D45), and the page has the same title in both
  views (D65). The path once called "Full reading" is now "Every verse" (D68), because
  people confused it with Full view.
- **We use only our own translations and texts in the public domain** (D5, D8, D22). Modern
  translations are protected by copyright, and we do not ask for permission. Each language
  offers only the translations it really has (D51).
- **There is one text size for both views** (D21, D41), which you change with the button or
  with two fingers.
- **Bengali digits come from a second font** (D70), because the ১ in the first one was too
  short.
- **Every picture looks different** (D26), since pictures that resemble each other do not
  help the memory. The picture reaches from edge to edge, with a soft copy behind the text
  (D63).
- **Search was added only because it is instant** (D85). A feature must never make the app
  slower (D86).

## Listen and downloads (lessons 11 and 12)
- **The Sanskrit is spoken, and chanting is a choice** (D39). A third choice leaves it out, for people who only want the meaning (D104). The Bengali is in your own voice
  (D35, D40), because the ready-made voices sounded artificial or did not sound like
  Kolkata.
- **All recordings are equally loud, and a script checks this** (D38). We added the check after
  the Hindi recordings once came out far too quiet.
- **The recordings are not part of the app** (D31, D36, D42). They would make it much larger,
  and most readers need only one language.
- **Large downloads use only Wi-Fi unless the reader decides otherwise** (D77, D80), because
  nobody should lose mobile data to us. On mobile data, the app gets the next three verses,
  which is enough to keep listening smooth. Tapping Download all is such a decision, so it
  works on mobile data too (D113). Many readers never use Wi-Fi.
- **An older app keeps its recordings** (D112). New recordings are put beside the old ones, and
  only newer app versions play them, so nobody has to know who has updated.
- **Each chapter can be downloaded as one file** (D74). The free server allows 100,000 requests
  a day for all readers together. With one file for each chapter, Download all needs only 36
  requests instead of 1,402.
- **Nothing may ever be charged to you** (D42). If the limit is reached, new recordings are not
  available until 5:30 in the morning, India time, but no bill arrives.
- **The tanpura was made with our own code** (D43), so nobody can ask for a licence fee.
- **The highlighted words cost no speed** (D82). The time of every word was measured once and is
  stored in the app.
- **The player on the phone is needed so that Listen can continue outside the app** (D47). It must
  be tested on the same kind of build that readers get (D90), because it once disappeared there
  and nowhere else. It carries the name and picture of Shashwat (D91), and has a bar that can be
  dragged, Previous and Next instead of Stop, and the name of the chapter (D92).

## Bringing readers back without pressure (lessons 14 to 18)
- **There is a wheel, and a week of 5 days out of 7, but no streak** (project rules, D61). Missing
  a day should never feel like failing.
- **The reminder comes at most once a day and gives up after a week** (D59). It may come a few
  minutes late, because an exact time would need a special permission from Android.
- **The shared picture has the shape of a phone screen** (D60, D69), so that it fills a status.
- **The Feelings section shows a helpline** (D23, D80), because someone in real trouble may open it.
  In India the buttons open the phone with the number filled in. Elsewhere we link to a website
  that covers more than 100 countries.

## Settings, tips, updates and privacy (lessons 19 to 21)
- **Settings are in the order in which people are likely to need them** (D62). Those that few people
  need are on the Advanced page (D80).
- **Tips are few, and appear one at a time** (D30, D41). A switch turns them on or off (D48).
- **A bar tells the reader about a new version** (D19), as you asked. It never forces the reader to
  update.
- **The privacy policy is inside the app** (D89), so that it can be read without the internet.
