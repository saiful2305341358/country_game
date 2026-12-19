import 'package:country_game/game/typical_round_length.dart';
import 'package:country_game/services/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  int speed(int players, int turns) => StatsService.computeRoundPoints(
        totalPlayers: players,
        turnCount: turns,
      ).speedBonus;

  test('a typical round earns the same speed bonus at every player count', () {
    for (int n = 3; n <= 7; n++) {
      final typical = typicalRoundTurns[n]!;
      expect(speed(n, typical), 150, reason: '$n players, typical');
      expect(speed(n, typical ~/ 2), greaterThan(190), reason: '$n, fast');
      expect(speed(n, typical * 2), 50, reason: '$n players, slow');
      expect(speed(n, typical * 5), 50, reason: '$n players, very slow');
    }
  });

  test('3-player scoring loses 10 points per turn, down to 50', () {
    for (int turns = 0; turns <= 30; turns++) {
      final expected = 250 - turns * 10;
      expect(speed(3, turns), expected < 50 ? 50 : expected);
    }
  });

  test('round points are the set bonus plus the speed bonus', () {
    final score =
        StatsService.computeRoundPoints(totalPlayers: 7, turnCount: 170);
    expect(score.setBonus, 700);
    expect(score.roundPoints, 850);
  });
}
