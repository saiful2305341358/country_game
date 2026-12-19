import '../models/game_card.dart';
import '../models/game_player.dart';
import '../models/game_state.dart';

/// Keeps players' hands private in multiplayer rooms.
///
/// Only the host (the referee) knows every hand. Everyone else receives a state
/// in which other players' cards are replaced by placeholders, so the number of
/// cards stays right but not what they are.
class HiddenHands {
  static const String _idPrefix = 'hidden_';

  static bool isHidden(GameCard card) => card.id.startsWith(_idPrefix);

  static bool isVisible(GamePlayer player) => !player.hand.any(isHidden);

  /// [s] with every hand hidden except the one at [exceptSeat] (if any).
  static GameState hide(GameState s, {int? exceptSeat}) => _withHands(s, {
        for (final p in s.players)
          if (p.id != exceptSeat)
            p.id: [
              for (int i = 0; i < p.hand.length; i++)
                GameCard(id: '$_idPrefix${p.id}_$i', type: null),
            ],
      });

  /// [s] with the real cards of the seats in [hands] put back.
  static GameState reveal(GameState s, Map<int, List<GameCard>> hands) =>
      _withHands(s, hands);

  /// Fills in the hands of [next] that are already known from [previous], the
  /// state of the same round at the same turn or one turn earlier.
  ///
  /// A move is public (which card was taken and which slot it went to), so no
  /// hand has to be sent again. Returns null when [next] is any other turn.
  static GameState? carryOver(GameState previous, GameState next) {
    final movesAhead = next.turnCount - previous.turnCount;
    if (movesAhead != 0 && movesAhead != 1) return null;
    if (previous.totalPlayers != next.totalPlayers) return null;

    final hands = <int, List<GameCard>>{
      for (final p in previous.players)
        if (isVisible(p)) p.id: List<GameCard>.of(p.hand),
    };
    if (movesAhead == 1) {
      final slot = next.lastMoveHandIndex;
      final taken = next.lastTakenCard;
      if (slot == null || taken == null) return null;
      final moverHand = hands[next.lastMovePlayerIndex];
      if (moverHand != null) {
        if (slot < 0 || slot >= moverHand.length) return null;
        moverHand[slot] = taken;
      }
    }
    return _withHands(next, hands);
  }

  static GameState _withHands(GameState s, Map<int, List<GameCard>> hands) {
    final players = [
      for (final p in s.players)
        hands.containsKey(p.id) ? p.copyWith(hand: hands[p.id]) : p,
    ];
    return s.copyWith(
      players: players,
      winner: s.winner == null ? null : players[s.winner!.id],
    );
  }
}
