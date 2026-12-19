import 'dart:math';

import 'package:country_game/game/bot_strategy.dart';
import 'package:country_game/game/game_engine.dart';
import 'package:country_game/game/typical_round_length.dart';
import 'package:country_game/models/card_type.dart';
import 'package:country_game/models/game_card.dart';
import 'package:country_game/models/game_player.dart';
import 'package:country_game/models/game_settings.dart';
import 'package:country_game/models/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

GameState newRound(int players, int seed) {
  final engine = GameEngine(
    initialSettings: const GameSettings(animationsEnabled: false),
  );
  engine.startNewGame(
    totalPlayers: players,
    randomSeed: seed,
    deferBotStart: true,
  );
  final state = engine.state!;
  engine.dispose();
  return state;
}

void main() {
  for (final difficulty in BotDifficulty.values) {
    test('rounds always end on ${difficulty.name}', () {
      for (int players = 3; players <= 7; players++) {
        for (int seed = 0; seed < 25; seed++) {
          final random = Random(seed);
          final engine = GameEngine(
            initialSettings: const GameSettings(animationsEnabled: false),
          );
          engine.startNewGame(
            totalPlayers: players,
            randomSeed: seed,
            deferBotStart: true,
          );
          while (!engine.state!.isGameOver && engine.state!.turnCount < 5000) {
            engine.makeMove(BotStrategy.chooseDiscard(
              state: engine.state!,
              difficulty: difficulty,
              random: random,
            ));
          }
          expect(engine.state!.isGameOver, isTrue,
              reason: '$players players, seed $seed never finished');
          engine.dispose();
        }
      }
    });
  }

  test('bots only vary their play in overlong rounds', () {
    final start = newRound(5, 1);
    Set<String> picks(int turn) => {
          for (int i = 0; i < 200; i++)
            BotStrategy.chooseDiscard(
              state: start.copyWith(turnCount: turn),
              difficulty: BotDifficulty.hard,
              random: Random(i),
            ).id,
        };
    expect(picks(typicalRoundTurns[5]!), hasLength(1));
    expect(picks(typicalRoundTurns[5]! * 2).length, greaterThan(1));
  });

  test('bots never miss a win, even when they vary their play', () {
    final start = newRound(3, 1);
    final target = start.activeTypes[0];
    final other = start.activeTypes[1];
    GameCard card(CountryType type, int i) =>
        GameCard.ordinary(id: 'card_${type.id}_$i', type: type);
    final bot = start.currentPlayer;
    final players = List<GamePlayer>.of(start.players);
    players[bot.id] = bot.copyWith(
      hand: [card(target, 1), card(other, 1), card(target, 2)],
    );
    final state = start.copyWith(
      players: players,
      tableCard: card(target, 3),
      isOpeningMove: false,
      turnCount: 500,
    );
    for (int i = 0; i < 200; i++) {
      for (final difficulty in BotDifficulty.values) {
        final pick = BotStrategy.chooseDiscard(
          state: state,
          difficulty: difficulty,
          random: Random(i),
        );
        expect(pick.type, other);
      }
    }
  });
}
