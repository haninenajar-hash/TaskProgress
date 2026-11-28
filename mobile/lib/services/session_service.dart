import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/user.dart';

/// Données conservées sur le téléphone (SharedPreferences) :
/// jeton de session, utilisateur connecté, adresse du serveur et e-mail mémorisé.
class SessionService {
  static const _tokenKey = 'TOKEN';
  static const _userKey = 'USER';
  static const _apiUrlKey = 'API_URL';
  static const _rememberKey = 'REMEMBER';
  static const _emailKey = 'EMAIL';

  static String? token;
  static AppUser? currentUser;
  static String apiUrl = AppConfig.defaultApiUrl;

  /// Charge la session enregistrée au démarrage de l'application.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString(_tokenKey);
    apiUrl = prefs.getString(_apiUrlKey) ?? AppConfig.defaultApiUrl;
    final userJson = prefs.getString(_userKey);
    currentUser = userJson == null ? null : AppUser.fromJson(jsonDecode(userJson));
  }

  static Future<void> save(String newToken, AppUser user) async {
    token = newToken;
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, newToken);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  static Future<void> updateUser(AppUser user) async {
    currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  static Future<void> clear() async {
    token = null;
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<void> setApiUrl(String url) async {
    apiUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, url);
  }

  // Pattern « Se souvenir de moi » : seul l'e-mail est mémorisé, jamais le mot de passe.
  static Future<(bool, String)> rememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getBool(_rememberKey) ?? false, prefs.getString(_emailKey) ?? '');
  }

  static Future<void> setRememberedEmail(bool remember, String email) async {
    final prefs = await SharedPreferences.getInstance();
    if (remember) {
      await prefs.setBool(_rememberKey, true);
      await prefs.setString(_emailKey, email);
    } else {
      await prefs.remove(_rememberKey);
      await prefs.remove(_emailKey);
    }
  }
}
