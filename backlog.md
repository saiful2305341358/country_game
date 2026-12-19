# Backlog

Ideas to improve the Country Card Game. Add new ideas under **Ideas**; move them along as they progress.

Format: `- [ ] Short title — what and why (optional notes)`

Publishing to Google Play / the App Store is tracked separately in [RELEASE.md](RELEASE.md).

## Ideas

- [ ] 

## Planned

- [ ] **Multiplayer: play with friends via Internet and nearby Wi-Fi / hotspot** — real human opponents instead of bots, with the same rules, cards and table as offline play. Source: feature request plus the `game_screens.drawio.xml` diagram. Nearby play uses Wi-Fi / hotspot instead of Bluetooth (decided: it works with Android and iPhone together, handles all 7 players reliably, and shares its code with Internet play).
  - [x] **Stage 1: Home screen redesign**: three options, **Play Offline** (the current game, unchanged), **Play with Friends**, and **Play Online Multiplayer** (shown as "Coming soon"). Keep the existing logo, card design, visual identity and background colour; layout, buttons and navigation may be redesigned (clean, modern, minimal), following the diagram.
  - [x] **Stage 1: Play with Friends screen**: choose **Play via Internet** or **Play nearby (Wi-Fi / Hotspot)**.
  - [x] **Stage 2: Internet rooms (Supabase)**
    - Create Room: auto-generate a unique 3-digit room code and show it for the host to share.
    - Join Room: a text field for the code; validate it, then join if the room exists.
  - [x] **Stage 3: Nearby rooms (Wi-Fi / hotspot)**: the same flow as Internet. The host phone runs the game server on the local network (its own hotspot or a shared Wi-Fi); the other players connect to it. Rooms use a 3-digit code, and rooms on the network are also discovered automatically. No internet data is used. Show a short hint on how to turn on and join a hotspot.
  - [ ] **Synchronized gameplay**: reuse the existing engine, cards and table. Every device sees the same moves and turn order, and moves are only accepted from the player whose turn it is.
  - [ ] Offline play must keep working exactly as now, with no regressions.
  - [x] Hide other players' cards from the shared room data: each phone is sent only its own hand. Hands can still be worked out by tracking every move, because the deal (one card of each country) and all swaps are public; preventing that would need a rule change such as a random deal.
  - [ ] Online rounds are not recorded in Player Stats (to keep the offline leaderboard clean); decide whether to track online wins separately.
  - [x] Show when a player's connection drops: OFFLINE in the lobby and a notice at the table, for Internet and nearby rooms. Nearby rooms remove the player after 20 s; in Internet rooms the seat is kept until they return or the host stops the round from the ⚙ menu.
  - [ ] Nearby rooms on iPhone: automatic room discovery needs Apple's multicast entitlement; until then iPhones join with the code (which always works).
  - Room rules (decided, apply to Internet and Nearby):
    - No bots: every seat is a real player.
    - No fixed player count: a round can start once at least 3 players are in the room (the game supports up to 7). Each round is dealt for the players present (N players → N-card winning set).
    - A player who joins during a round appears to everyone as a join request and is dealt in from the next round.
    - The room stays open across rounds; the room creator decides how many rounds to play and when to close the room. The code is freed when the room closes.
    - Handle disconnects, leaving, wrong codes and lost connections.

## In progress

## Done

- [x] Bot difficulty setting — Easy / Normal / Hard in Settings (Easy is the previous behaviour and stays the default).

## From code review (suggestions, keep or delete)

- [ ] Decide the future of the React port in `src/` — keep it in sync with the Flutter app, or remove it.
- [x] Speed bonus with many players — the bonus now compares a round with the typical length for its player count (`typicalRoundTurns`). Before, 5–7 player rounds, and most 4-player rounds, got the 50-point minimum.
- [x] Normal and Hard bots played identically — Normal bots now make a mistake about one turn in N (N players). People win clearly more often on Normal than on Hard with 5–7 players; with 3–4 players rounds are so short that it makes little difference.
- [x] Easy was not the easiest with 3 to 5 players — bots released the cards you collect even when another bot played next and took them. Now only the bot just before you does, and Easy bots make more mistakes than Normal ones. With 3 players all levels are about equal, because rounds last only about 3 turns each.
- [x] Rounds that never finish — bots could repeat the same swaps forever, mostly with 5 or 6 players. They now vary their play once a round runs well past its typical length.
