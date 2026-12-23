import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  const AppPreferences();

  static const _lastUsedAccountKey = 'last_used_account_id';

  Future<String?> getLastUsedAccountId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastUsedAccountKey);
  }

  Future<void> setLastUsedAccountId(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastUsedAccountKey, accountId);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastUsedAccountKey);
  }
}

final appPreferencesProvider = Provider<AppPreferences>((ref) {
  return const AppPreferences();
});
