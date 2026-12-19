import 'package:country_game/models/game_card.dart';
import 'package:country_game/models/game_state.dart';
import 'package:country_game/online/host_referee.dart';
import 'package:country_game/online/presence_tracker.dart';
import 'package:country_game/online/room_session.dart';
import 'package:country_game/screens/online_room_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A room with Ana (host), Ben and Cy whose connections the test controls.
class FakeRoom extends RoomSession {
  static const names = ['Ana', 'Ben', 'Cy'];

  final Set<String> offline = {};
  @override
  final String myUserId;
  @override
  RoomStatus status;
  @override
  final GameState gameState = HostReferee.startRound(names);

  FakeRoom({required this.myUserId, this.status = RoomStatus.playing});

  void setOffline(Set<String> ids) {
    offline
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  @override
  String get code => '123';
  @override
  String get hostUserId => 'Ana';
  @override
  int get round => 1;
  @override
  List<RoomMember> get members => [
        for (final n in names)
          RoomMember(
            userId: n,
            name: n,
            joinedAt: DateTime(2026),
            connected: !offline.contains(n),
          ),
      ];
  @override
  List<String> get seats => status == RoomStatus.playing ? names : const [];
  @override
  String? get notice => null;
  @override
  String? takeError() => null;
  @override
  bool get isSubmittingMove => false;
  @override
  Future<void> startRound() async {}
  @override
  Future<void> backToLobby({String? notice}) async {}
  @override
  Future<void> playCard(GameCard card) async {}
  @override
  Future<void> leave() async {}
}

void main() {
  group('PresenceTracker', () {
    testWidgets('reports a phone only after the grace period', (tester) async {
      var changes = 0;
      final t = PresenceTracker(
          onChanged: () => changes++, grace: const Duration(seconds: 4));
      addTearDown(t.dispose);

      t.update({'a'});
      expect(t.isOffline('b'), isFalse, reason: 'never seen: still connecting');

      t.update({'a', 'b'});
      t.update({'a'});
      await tester.pump(const Duration(seconds: 3));
      expect(t.isOffline('b'), isFalse);
      t.update({'a', 'b'}); // a short drop
      await tester.pump(const Duration(seconds: 5));
      expect(t.isOffline('b'), isFalse);
      expect(changes, 0);

      t.update({'a'});
      await tester.pump(const Duration(seconds: 2));
      t.update({'a'}); // other updates do not restart the wait
      await tester.pump(const Duration(seconds: 2));
      expect(t.isOffline('b'), isTrue);
      expect(changes, 1);

      t.update({'a', 'b'});
      expect(t.isOffline('b'), isFalse);
      expect(changes, 2);
    });
  });

  group('OnlineRoomScreen', () {
    Future<void> open(WidgetTester tester, FakeRoom room) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(MaterialApp(home: OnlineRoomScreen(session: room)));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('the table shows who lost connection until they return',
        (tester) async {
      final room = FakeRoom(myUserId: 'Ana');
      await open(tester, room);
      expect(find.textContaining('lost connection'), findsNothing);

      room.setOffline({'Ben', 'Cy'});
      await tester.pump();
      expect(find.textContaining('Ben, Cy lost connection'), findsOneWidget);
      expect(find.textContaining('stop the round'), findsOneWidget);
      expect(tester.takeException(), isNull);

      room.setOffline({});
      await tester.pump();
      expect(find.textContaining('lost connection'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('only the host is told about stopping the round',
        (tester) async {
      final room = FakeRoom(myUserId: 'Ben')..offline.add('Cy');
      await open(tester, room);
      expect(find.textContaining('Cy lost connection'), findsOneWidget);
      expect(find.textContaining('stop the round'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the lobby tags an offline player', (tester) async {
      final room = FakeRoom(myUserId: 'Ana', status: RoomStatus.lobby);
      await open(tester, room);
      expect(find.text('OFFLINE'), findsNothing);
      room.setOffline({'Cy'});
      await tester.pump();
      expect(find.text('OFFLINE'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
