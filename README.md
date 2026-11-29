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

## Status

Milestone 1 is done: all screens from the design, working swipe deck, light and dark themes, with sample cards.
Sign-in buttons are placeholders that continue without an account.

| Milestone | State |
|---|---|
| 1. Swipe UI, all screens, themes | Done |
| 2. Real content: RSS + Hacker News fetch, parse, dedupe, cache | Next |
| 3. Storage: database for saved stories, seen items, taste | |
| 4. Ranking from taste + "Surprise me" exploration | |
| 5. Accounts / sync (e.g. Firebase), notifications, icon | |

## Layout

```
lib/core      theme tokens (light/dark), shared widgets, sample data
lib/domain    FeedItem, DeckNotifier (all deck state), app settings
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

When real feeds arrive (milestone 2), new cards will only be appended after the current position, and
each fetch carries a request number so an older, slower response can't overwrite a newer one.

## Fonts

Inter and Space Grotesk, bundled under the SIL Open Font License (see `assets/fonts/`).
