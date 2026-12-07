import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStore extends ChangeNotifier {
  TokenStore({required String defaultApiKey}) : _apiKey = defaultApiKey;

  static const String _keyName = 'themealdb_api_key';

  String _apiKey;

  String get apiKey => _apiKey;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    _apiKey = prefs.getString(_keyName) ?? _apiKey;

    notifyListeners();
  }

  Future<void> updateApiKey(String newKey) async {
    final key = newKey.trim();

    if (key.isEmpty || key == _apiKey) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_keyName, key);

    _apiKey = key;
    notifyListeners();
  }
}
