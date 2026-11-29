# Tindex

Swipe through the news like a dating app.

| Gesture | Effect |
|---|---|
| Swipe right | Like: you'll see more like this (trains recommendations only) |
| Swipe left | Skip: you'll see less like this (trains recommendations only) |
| Swipe up | Save to the Saved tab (does not change recommendations) |
| Tap | Open the article |
| Undo button | Bring the last card back and reverse its effect |

Platform: Android only. Everything stays on the phone for now (no account backend yet).

## Run

```bash
flutter pub get
flutter run
```

```bash
flutter test
```

```bash
TINDEX_LIVE=1 flutter test test/live_smoke_test.dart   # optional: fetches the real feeds
```

## Where stories come from

Sources are listed in `lib/data/sources.dart` (one line each). Every refresh:

1. All enabled sources are fetched at the same time. One that fails (timeout, 403, bad XML) is reported
   and skipped; the rest still load.
2. RSS and Atom are parsed (`feed_parser.dart`): HTML and entities cleaned, images found from
   `media:content`, `media:thumbnail`, enclosures or the story body, dates read in both formats,
   links made `https`. Hacker News comes from its official API (`hn_service.dart`).
3. Stories are matched to the onboarding topics by keyword (`topics.dart`), so likes teach the model
   about topics.
4. Results are merged one-from-each-source in turn, with duplicates removed by link and by headline,
   and anything over a week old dropped (`feed_repository.dart`).
5. They are added to the end of the deck and saved to a JSON cache so the next launch opens instantly
   and works offline. When fewer than 10 cards remain, the app refreshes in the background (at most
   every 2 minutes).

## Status

Milestones 1 to 4 are done: all screens, the swipe deck, light and dark themes, real stories from
BBC News, The Guardian, NPR, Al Jazeera, Ars Technica, The Verge and Hacker News, and everything the
app learns or you choose is saved on the phone, and the unseen stories are ordered by what you like.
Sign-in buttons are placeholders that continue without an account.

| Milestone | State |
|---|---|
| 1. Swipe UI, all screens, themes | Done |
| 2. Real content: RSS + Hacker News fetch, parse, dedupe, cache | Done |
| 3. Storage: database for saved stories, seen items, taste, settings | Done |

| 4. Ranking from taste + "Surprise me" exploration | Done |
| 5. Accounts / sync (e.g. Firebase), notifications, icon | Next (see `docs/GOOGLE_SIGN_IN.md`) |

## Layout

```
lib/core      theme tokens (light/dark), shared widgets, sample data
lib/data      sources list, RSS/Atom parser, Hacker News, repository, feed cache, topic matching,
             db/ (SQLite tables) and store.dart (loading and saving)
lib/domain    FeedItem, DeckNotifier (all deck state), ranker (taste scoring), FeedController (fetching), app settings
lib/features  onboarding (sign in, topics), deck, article, saved, profile, shell (pill nav)
test          deck logic, swipe race scenarios, end-to-end flow on two screen sizes
```

## Swipe race conditions: how the deck avoids them

The swipe is written by hand (no swipe library) so these rules can be enforced:

1. **Commit first, animate after.** A swipe updates the deck synchronously the moment it is decided.
   The card that flies away is a "ghost" copy with its own animation. Nothing in the deck waits for an
   animation or timer to finish, so there are no late callbacks to apply to the wrong card.
2. **Swipes are keyed by card id.** `DeckNotifier.swipe(id, action)` does nothing unless that card is on
   top. A double fling, or a drag that ends after an undo, can't skip a second card.
3. **Each top card gets its own gesture detector** (keyed by id), so a new card never inherits a
   half-finished drag.
4. **Undo removes the ghost** of the card it brings back, so a card is never drawn twice, and undo pulls
   it back from wherever it is mid-flight.
5. **Animation controllers are cleaned up** after the frame that stops drawing them, and all of them on
   dispose (leaving the tab or screen mid-flight is tested).
6. Opening an article and finishing onboarding are guarded against double taps.

`test/swipe_deck_test.dart` covers these: two fast flings, undo mid-flight, a drag still in progress
during undo, undo spam, and disposing mid-animation.

### Fetching, same idea (`lib/domain/feed_controller.dart`)

7. New stories are only ever **added at the end** of the deck, so a fetch finishing mid-drag can't change
   the card under your finger or break undo.
8. **Every fetch has a number**, and only the newest one's result counts, so a slow old response can't
   overwrite a newer one.
9. Results are filtered by the sources that are on **now**, so switching a source off mid-fetch can't
   bring it back. Turning one on starts a new fetch.
10. The cache is shown at start-up only if no fresh fetch has landed yet, cache writes are queued, and
    nothing touches state after the app is closed.

`test/feed_controller_test.dart` and the last two tests in `test/swipe_deck_test.dart` cover these.

## How stories are ordered (`lib/domain/ranker.dart`)

Each unseen story gets a score: how much you like it plus how fresh it is.

- **Topic and source:** likes add to a topic (and a little to its publisher), skips subtract half as much.
  Hacker News counts as its own kind. The total is squashed, so a long streak of likes can't bury
  everything else for good.
- **Fresh stories** get a boost that fades over about a day, so with nothing learned yet the newest come first.
- **Surprise me** (Settings, 0 to 40%): that share of stories you haven't shown interest in are picked
  by a fixed pseudo-random draw and spread evenly through the list. A topic you love is never used as a
  surprise. The draw is fixed while the app runs, so cards don't jump around, and changes on each launch.
- **Race rules:** the ranker only reorders cards from the fourth unseen card onwards. The card you're
  dragging, the one drawn beneath it, and every swiped card never move, so undo always finds its card.
  Ranking is a pure function (same input, same output, in any order), so it's safe after every swipe,
  every fetch and every change of the slider. `test/ranker_test.dart` includes a random stress test of
  these rules.

Not done yet: weights don't fade with time, so very old likes count as much as new ones.

## What is saved on the phone

SQLite via drift (`lib/data/db/app_database.dart`; regenerate with
`dart run build_runner build` after changing a table):

| Table | Holds |
|---|---|
| `saved_stories` | Stories you saved (whole story, so Saved works offline) |
| `seen_stories` | Every swiped story and what you did, so it never comes back (kept 45 days, max 5000) |
| `taste_weights` | What the app has learned: `cat:Tech`, `src:BBC News`, ... |
| `prefs` | Theme, text size, "Surprise me", sources switched off, onboarding done |

Race-safety rules (`lib/data/store.dart`):

11. **Everything is read once, before the first screen.** A fast feed can't add stories you already
    swiped, and a returning user never flashes through sign-in.
12. **The screen is the truth, the disk follows.** Each change is applied in memory immediately and also
    queued for disk. The queue writes one change at a time in the order they happened, each swipe in a
    single transaction (seen + saved + taste together), so what's on disk matches what was on screen
    however fast you swipe or undo.
13. **A failed write never breaks anything.** It is logged and skipped, and the writes behind it still run.
    If the database can't be opened at all the app runs without saving.

`test/store_test.dart` covers these, including a random mix of 300 swipes, undos, saves and resets
checked against the disk, closing and reopening a real database file, and a database that fails every write.

## Fonts

Inter and Space Grotesk, bundled under the SIL Open Font License (see `assets/fonts/`).
