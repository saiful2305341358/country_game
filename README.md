# Country Card Game

An offline, landscape card-trading game for 3 to 7 players (you plus bots), built with Flutter.

## Rules

- With **N** players there are N countries in play, N cards of each, plus one neutral **Global** card (N × N + 1 cards).
- Every player starts with one card of each active country. The Global card starts on the table.
- On your turn you take the face-up table card and put one card from your hand in its place.
- **Same-type restriction:** you cannot put down a card of the same country as the card currently on the table. The Global card can always be played, and any card can be played onto it.
- The first player to hold **N cards of one country** wins. The Global card never counts toward a set.

Bot difficulty is chosen in **Settings** (see `lib/game/bot_strategy.dart`):

- **Easy** (default): the bot that plays just before you passes you cards of the country you are collecting (it looks at your hand to do this), and bots make mistakes more often than on Normal.
- **Normal**: bots only see their own hand and play for themselves, but sometimes make a mistake and give up a good card.
- **Hard**: bots always pursue their strongest set.

## Play with friends

Home → **Play with Friends**, then:

- **Play via Internet**: rooms run on Supabase (database setup in `supabase/rooms.sql`), so friends can be anywhere.
- **Play Nearby**: one phone turns on its hotspot (or everyone joins the same Wi-Fi) and hosts the room; no internet data is used. Available in the Android, iOS and desktop apps, not in the browser.

One player creates a room and shares its 3-digit code; friends join with the code. Every seat is a real player: a round starts with 3 to 7 players, people who join mid-round are dealt in from the next round, and the room stays open until the host closes it.

## Running

```sh
flutter pub get
flutter run          # Android / iOS / desktop
flutter run -d chrome
flutter test
```

## Project layout

| Path | Contents |
| --- | --- |
| `lib/game/` | Rules engine: deck creation, initial deal, move validation, win detection, bot strategy |
| `lib/models/` | Immutable game data (cards, players, game state, settings) |
| `lib/services/` | Audio, haptics, stats and settings persistence (web: `localStorage`; mobile: native prefs over the `native_feedback` method channel in `MainActivity.kt` / `AppDelegate.swift`) |
| `lib/screens/`, `lib/widgets/` | UI |
| `test/` | Engine and widget tests |
| `src/`, `index.html`, `package.json` | A separate React/Vite port of the same game (`npm install && npm run dev`) |
