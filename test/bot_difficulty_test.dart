import 'dart:math';

import 'package:country_game/game/bot_strategy.dart';
import 'package:country_game/game/game_engine.dart';
import 'package:country_game/models/game_card.dart';
import 'package:country_game/models/game_settings.dart';
import 'package:country_game/models/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// A person who always collects their biggest set.
GameCard personPick(GameState s, Random random) {
  final me = s.currentPlayer;
  int value(GameCard c) => c.isStartingCard
      ? 0
      : me.countOfType(c.type!) + (s.tableCard.type == c.type ? 1 : 0);
  final legal = me.hand.where(s.isLegalDiscard).toList()..shuffle(random);
  return legal.reduce((a, b) => value(b) < value(a) ? b : a);
}

/// How many of [rounds] seeded rounds the person at seat 0 wins.
int personWins(int players, BotDifficulty difficulty, {int rounds = 400}) {
  final random = Random(players);
  var wins = 0;
  for (int seed = 0; seed < rounds; seed++) {
    final engine = GameEngine(
      initialSettings: const GameSettings(animationsEnabled: false),
    );
    engine.startNewGame(
      totalPlayers: players,
      randomSeed: seed,
      deferBotStart: true,
    );
    while (!engine.state!.isGameOver) {
      final s = engine.state!;
      engine.makeMove(s.currentTurnPlayerIndex == 0
          ? personPick(s, random)
          : BotStrategy.chooseDiscard(
              state: s,
              difficulty: difficulty,
              random: random,
            ));
    }
    if (engine.state!.winner!.id == 0) wins++;
    engine.dispose();
  }
  return wins;
}

void main() {
  test('people win most often on Easy', () {
    for (final players in [4, 5, 6, 7]) {
      final easy = personWins(players, BotDifficulty.easy);
      final normal = personWins(players, BotDifficulty.normal);
      expect(easy, greaterThan(normal * 1.15),
          reason: '$players players: $easy wins on Easy, $normal on Normal');
    }
    // 3-player rounds are too short for the level to matter much.
    final easy = personWins(3, BotDifficulty.easy);
    final hard = personWins(3, BotDifficulty.hard);
    expect(easy, greaterThan(hard * 0.85),
        reason: '3 players: $easy wins on Easy, $hard on Hard');
  });

  test('people win clearly more often on Normal than on Hard', () {
    for (final players in [5, 6, 7]) {
      final normal = personWins(players, BotDifficulty.normal);
      final hard = personWins(players, BotDifficulty.hard);
      expect(normal, greaterThan(hard * 1.5),
          reason: '$players players: $normal wins on Normal, $hard on Hard');
    }
  });
}
