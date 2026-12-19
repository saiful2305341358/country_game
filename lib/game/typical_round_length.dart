/// Typical length of a round in turns (all players together) by player count,
/// measured by simulating bot games. More players need far more turns, also per
/// player. Used for the speed bonus and to notice rounds that are stuck.
const Map<int, int> typicalRoundTurns = {
  3: 10,
  4: 24,
  5: 55,
  6: 115,
  7: 170,
};
