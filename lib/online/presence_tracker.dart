import 'dart:async';

/// Works out which players of an Internet room have lost their connection from
/// the list of phones that are currently online.
///
/// A phone counts as offline only after it was seen online and has then been
/// missing for [grace], so short drops and people who are still connecting are
/// not reported.
class PresenceTracker {
  final Duration grace;
  final void Function() onChanged;

  final Set<String> _seen = {};
  final Set<String> _offline = {};
  final Map<String, Timer> _missing = {};

  PresenceTracker({
    required this.onChanged,
    this.grace = const Duration(seconds: 4),
  });

  bool isOffline(String userId) => _offline.contains(userId);

  /// Takes the complete list of users who are online now.
  void update(Set<String> online) {
    _seen.addAll(online);
    var changed = false;
    for (final id in _seen) {
      if (online.contains(id)) {
        _missing.remove(id)?.cancel();
        if (_offline.remove(id)) changed = true;
      } else if (!_offline.contains(id)) {
        _missing[id] ??= Timer(grace, () {
          _missing.remove(id);
          _offline.add(id);
          onChanged();
        });
      }
    }
    if (changed) onChanged();
  }

  void dispose() {
    for (final timer in _missing.values) {
      timer.cancel();
    }
    _missing.clear();
  }
}
