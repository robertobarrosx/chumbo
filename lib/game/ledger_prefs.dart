import 'package:shared_preferences/shared_preferences.dart';

import 'ledger.dart';

/// Keeps the ledger in the private storage of the app:
/// `Ledger.open(PrefsStore())`.
class PrefsStore implements LedgerStore {
  static const _key = 'caderneta';

  // Late, so a missing plugin fails inside [Ledger.open], which copes with it.
  late final _prefs = SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(_key);
  @override
  Future<void> write(String text) => _prefs.setString(_key, text);
}
