import 'dart:math';

import '../models/card_type.dart';
import '../models/game_card.dart';
import '../models/game_settings.dart';
import '../models/game_state.dart';
import 'move_validator.dart';
import 'typical_round_length.dart';

/// Encapsulates a bot's selected discard card along with a context-aware,
/// human-like deliberation ("think") delay in milliseconds.
class BotDecision {
  final GameCard discardCard;
  final int thinkDelayMs;
  final bool isHesitantChoice;

  const BotDecision({
    required this.discardCard,
    required this.thinkDelayMs,
    this.isHesitantChoice = false,
  });
}

class BotStrategy {
  static final Random _random = Random();

  /// How often a bot plays an unexpected card in an overlong round.
  static const double _shakeUpChance = 0.15;

  /// Evaluates legal discards for the active bot and returns both the optimal [GameCard]
  /// and a natural, human-like `thinkDelayMs` scaled to the decision's complexity.
  ///
  /// [difficulty] controls how generous the bot is; see [BotDifficulty].
  /// [random] decides when a bot makes a mistake on Easy or Normal, or varies its play in
  /// an overlong round (pass a seeded one in tests).
  static BotDecision evaluateDecision({
    required GameState state,
    int baseDelayMs = 1650,
    BotDifficulty difficulty = BotDifficulty.easy,
    Random? random,
  }) {
    final bot = state.currentPlayer;
    final hand = bot.hand;
    final winningSetSize = state.totalPlayers;

    // Filter strictly legal cards
    final legalCards = hand.where((card) {
      final validation = MoveValidator.validateMove(
        state: state,
        discardCard: card,
      );
      return validation.isValid;
    }).toList();

    if (legalCards.isEmpty) {
      throw StateError(
        'Critical engine state: No legal move found for bot ${bot.name}',
      );
    }

    // Deterministic per-bot / per-turn micro-variation (-40ms .. +60ms)
    // so consecutive bots feel organic rather than mechanical.
    final cadenceJitterMs = (((state.turnCount * 37 + bot.id * 53) % 101) - 40);

    if (legalCards.length == 1) {
      final quickDelay =
          (baseDelayMs * 0.36 + cadenceJitterMs).round().clamp(420, 1100);
      return BotDecision(
        discardCard: legalCards.first,
        thinkDelayMs: quickDelay,
        isHesitantChoice: false,
      );
    }

    final tableCard = state.tableCard;
    final typeCountsInHand = bot.ordinaryTypeCounts;

    // Easy only: when the human plays next, find the country they are collecting
    // so the bot can put such a card on the table for them. If another bot plays
    // next it would take the card instead, which makes the game harder.
    // This is the only place a bot reads another player's hand.
    final bool isHumanNext =
        ((state.currentTurnPlayerIndex + 1) % state.totalPlayers) == 0;
    CountryType? humanTargetType;
    int humanMaxCount = 0;
    for (final p in state.players) {
      if (difficulty == BotDifficulty.easy && isHumanNext && p.isHuman) {
        final humanCounts = p.ordinaryTypeCounts;
        for (final entry in humanCounts.entries) {
          if (entry.value > humanMaxCount ||
              (entry.value == humanMaxCount && entry.key == p.homeType)) {
            humanMaxCount = entry.value;
            humanTargetType = entry.key;
          }
        }
        humanTargetType ??= p.homeType;
        break;
      }
    }

    // Easy/Normal: on alternate turns bots go easy on their own set-building.
    final bool isRelaxedPivotTurn = difficulty != BotDifficulty.hard &&
        ((state.turnCount + bot.id) % 2) == 0;

    // Determine bot's primary strategic target type
    CountryType? targetType;
    int maxCount = 0;
    for (final entry in typeCountsInHand.entries) {
      int effectiveCount = entry.value;
      if (!tableCard.isStartingCard && tableCard.type == entry.key) {
        effectiveCount += 1;
      }
      // Prefer pursuing a country different from the human player's leading set
      if (humanTargetType != null &&
          entry.key == humanTargetType &&
          effectiveCount < winningSetSize) {
        effectiveCount = (effectiveCount - 1).clamp(0, winningSetSize);
      }
      if (effectiveCount > maxCount) {
        maxCount = effectiveCount;
        targetType = entry.key;
      }
    }

    // Default target type to homeType if no strong preference
    targetType ??= bot.homeType;

    // Check if picking up tableCard immediately completes a winning set of N cards
    final bool completesWinningSet = !tableCard.isStartingCard &&
        tableCard.type != null &&
        (typeCountsInHand[tableCard.type!] ?? 0) >= (winningSetSize - 1);

    // Score each candidate card for discarding.
    // HIGHER score means MORE desirable to discard.
    GameCard? bestCandidate;
    double bestScore = -999999.0;
    double secondBestScore = -999999.0;

    for (int i = 0; i < legalCards.length; i++) {
      final candidate = legalCards[i];
      double score = 0.0;

      if (candidate.isStartingCard) {
        // Discarding starting card is favored when building a country set,
        // because the starting card cannot contribute to an N-card country victory.
        score += 85.0;
      } else {
        final cType = candidate.type!;
        final count = typeCountsInHand[cType] ?? 0;

        if (completesWinningSet && cType == tableCard.type) {
          // Never discard a card belonging to the set we are about to complete
          score -= 2000.0;
        } else if (humanTargetType != null &&
            cType == humanTargetType &&
            count < (winningSetSize - 1)) {
          // Friendly circulation: pass the human a card of their country.
          score += 145.0;
        } else if (cType == targetType) {
          if (isRelaxedPivotTurn && !completesWinningSet && count >= 2) {
            // Occasional casual pivot so bots do not race to N-of-a-kind at perfect speed
            score -= 55.0 * count;
          } else {
            score -= 180.0 * count;
          }
        } else {
          // Prefer discarding singletons over pairs or larger sets
          if (count == 1) {
            score += 115.0;
          } else if (count == 2) {
            score += isRelaxedPivotTurn ? 45.0 : 22.0;
          } else if (count >= winningSetSize - 1) {
            score -= isRelaxedPivotTurn ? 65.0 : 160.0;
          } else if (count >= 3) {
            score -= 90.0;
          }
        }

        // Subtle memory of the last taken card
        if (state.lastTakenCard != null &&
            !state.lastTakenCard!.isStartingCard &&
            state.lastTakenCard!.type == cType) {
          score -= 8.0;
        }

        // Slight preference to keep home type if count is tied
        if (cType == bot.homeType && cType != humanTargetType) {
          score -= 3.0;
        }

        // Small deterministic tie-breaker across hand slots
        score += ((i + state.turnCount) % 3) * 0.5;
      }

      if (score > bestScore) {
        secondBestScore = bestScore;
        bestScore = score;
        bestCandidate = candidate;
      } else if (score > secondBestScore) {
        secondBestScore = score;
      }
    }

    var chosen = bestCandidate ?? legalCards.first;

    // Sometimes a bot plays another card instead, unless it can win now.
    final rng = random ?? _random;
    final List<GameCard> others;
    if (completesWinningSet) {
      others = const [];
    } else if (rng.nextDouble() < _mistakeChance(difficulty, state)) {
      // Easy and Normal bots make mistakes; that is what sets Normal apart from
      // Hard (the relaxed turns above hardly ever change the choice). Less often with more
      // players: those rounds are longer, and with more mistakes some would
      // hardly end.
      others = legalCards.where((c) => c != chosen).toList();
    } else if (isOverlong(state) && rng.nextDouble() < _shakeUpChance) {
      // The scores can lead every player back to the same position, so a round
      // could repeat forever. Vary the play once it is well past its typical
      // length.
      others = legalCards
          .where((c) =>
              c.isStartingCard ||
              (typeCountsInHand[c.type!] ?? 0) < winningSetSize - 1)
          .toList();
    } else {
      others = const [];
    }
    if (others.isNotEmpty) chosen = others[rng.nextInt(others.length)];
    final scoreGap = (bestScore - secondBestScore).abs();

    // Determine human-like deliberation factor based on decision difficulty:
    // - Winning move or discarding Starting Card -> confident, brisk pause (0.40x)
    // - Forced to break a pair or very close tie between options -> longer deliberation (0.58x)
    // - Standard singleton swap -> balanced, deliberate human pause (0.48x)
    final bool isBreakingPair = !chosen.isStartingCard &&
        chosen.type != null &&
        (typeCountsInHand[chosen.type!] ?? 0) >= 2;
    final bool isCloseCall = scoreGap < 18.0 || isBreakingPair;

    final double complexityFactor;
    if (completesWinningSet || chosen.isStartingCard) {
      complexityFactor = 0.40;
    } else if (isCloseCall) {
      complexityFactor = 0.58;
    } else {
      complexityFactor = 0.48;
    }

    final int thinkDelayMs = (baseDelayMs * complexityFactor + cadenceJitterMs)
        .round()
        .clamp(480, 1450);

    return BotDecision(
      discardCard: chosen,
      thinkDelayMs: thinkDelayMs,
      isHesitantChoice: isCloseCall,
    );
  }

  static double _mistakeChance(BotDifficulty difficulty, GameState state) =>
      switch (difficulty) {
        BotDifficulty.easy => 1.5 / state.totalPlayers,
        BotDifficulty.normal => 1 / state.totalPlayers,
        BotDifficulty.hard => 0,
      };

  /// True once a round has lasted 1.5 times its typical length.
  static bool isOverlong(GameState state) {
    final typical = typicalRoundTurns[state.totalPlayers];
    return typical != null && state.turnCount >= typical * 1.5;
  }

  /// Evaluates legal discards for the active bot and chooses the optimal card.
  ///
  /// Guarantees:
  /// - Only selects strictly legal moves.
  /// - Treats Starting Card ("Total World") as neutral.
  /// - Reads the human's hand only on [BotDifficulty.easy] (to help them).
  /// - Targets collecting N cards of the same country (where N = state.totalPlayers).
  static GameCard chooseDiscard({
    required GameState state,
    BotDifficulty difficulty = BotDifficulty.easy,
    Random? random,
  }) {
    return evaluateDecision(
      state: state,
      difficulty: difficulty,
      random: random,
    ).discardCard;
  }
}
