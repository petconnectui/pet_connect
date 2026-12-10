import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/providers.dart';

// Choices kept on this phone or browser, separately for each account.
// When storage is unavailable they still work until the app closes.

String? _userId(Ref ref) => ref.watch(appUserProvider.select((u) => u.valueOrNull?.id));

/// Ids of the provider profiles the user marked with a heart.
final favouritesProvider = NotifierProvider<FavouritesNotifier, Set<String>>(FavouritesNotifier.new);

class FavouritesNotifier extends Notifier<Set<String>> {
  String _key = '';
  Future<void> _loaded = Future.value();

  @override
  Set<String> build() {
    _key = 'favourites_${_userId(ref)}';
    _loaded = _load(_key);
    return const {};
  }

  Future<void> _load(String key) async {
    try {
      final saved = (await SharedPreferences.getInstance()).getStringList(key);
      if (saved != null && key == _key) state = saved.toSet();
    } catch (_) {}
  }

  Future<void> toggle(String providerId) async {
    await _loaded;
    state = state.contains(providerId) ? ({...state}..remove(providerId)) : {...state, providerId};
    try {
      await (await SharedPreferences.getInstance()).setStringList(_key, state.toList());
    } catch (_) {}
  }
}

/// The Notifications switch: booking pop-ups for owners and providers,
/// the approvals badge for admins. On by default.
final alertsEnabledProvider = NotifierProvider<AlertsEnabledNotifier, bool>(AlertsEnabledNotifier.new);

class AlertsEnabledNotifier extends Notifier<bool> {
  String _key = '';
  Future<void> _loaded = Future.value();

  @override
  bool build() {
    _key = 'alerts_${_userId(ref)}';
    _loaded = _load(_key);
    return true;
  }

  Future<void> _load(String key) async {
    try {
      final saved = (await SharedPreferences.getInstance()).getBool(key);
      if (saved != null && key == _key) state = saved;
    } catch (_) {}
  }

  Future<void> set(bool on) async {
    await _loaded;
    state = on;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, on);
    } catch (_) {}
  }
}
