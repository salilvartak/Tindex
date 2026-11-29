# Tindex

Swipe through the news like a dating app. Right = like, left = skip, up/tap = open.
The app learns your taste on-device and shows more of what you like.

Platform: Android only.

## Sources
- RSS: BBC, The Guardian, NPR, Al Jazeera, Ars Technica, The Verge
- Hacker News official API

## Stack
Flutter, Riverpod, flutter_card_swiper, http + xml (RSS parsing), drift (SQLite),
cached_network_image, url_launcher.

## Layout
lib/core      theme, constants, source config
lib/data      rss/hn services, database, repositories
lib/domain    models, taste engine, ranker
lib/features  onboarding, deck, liked, settings

## Milestones
1. Swipe UI with mock cards, gestures, undo
2. Real content: RSS + HN fetch, parse, dedupe, cache
3. Storage: database, seen items, Liked list
4. Learning: taste engine, ranking, 15% exploration, onboarding
5. Polish: settings, "what I've learned", offline, icon
