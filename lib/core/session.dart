import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

/// Menyimpan token login di perangkat dan memberi tahu UI saat berubah.
class Session extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';

  String? _token;
  String? _communityScope;

  /// Random cache namespace, never a token or a username. Rotated on login.
  String? get communityCacheScope => _communityScope;

  String _newScope() {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(24, (_) => random.nextInt(256)));
  }

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  /// Dipanggil sekali saat aplikasi dibuka
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    if (_token == null && AppConfig.devToken.isNotEmpty) {
      _token = AppConfig.devToken;
    }
    if (_token != null) {
      _communityScope =
          prefs.getString('community_session_scope') ?? _newScope();
      await prefs.setString('community_session_scope', _communityScope!);
    }
    notifyListeners();
  }

  /// Dipanggil setelah login atau registrasi berhasil
  Future<void> signIn(String token) async {
    _communityScope = null;
    final prefs = await SharedPreferences.getInstance();
    await _clearCommunityCache(prefs);
    await prefs.setString(_tokenKey, token);
    _token = token;
    _communityScope = _newScope();
    await prefs.setString('community_session_scope', _communityScope!);
    notifyListeners();
  }

  /// Dipanggil saat logout
  Future<void> signOut() async {
    _communityScope = null;
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await _clearCommunityCache(prefs);
    notifyListeners();
  }

  /// Discard author snapshots after profile edits, including in-flight writes.
  Future<void> refreshCommunityCache() async {
    final token = _token;
    if (token == null) return;
    final previousScope = _communityScope;
    final nextScope = _newScope();
    _communityScope = nextScope;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (previousScope != null) {
        for (final key in prefs.getKeys().where(
          (key) =>
              key.startsWith('community_v2:') &&
              key.endsWith(':$previousScope'),
        )) {
          await prefs.remove(key);
        }
      }
      if (_token == token && _communityScope == nextScope) {
        await prefs.setString('community_session_scope', nextScope);
      }
    } catch (_) {
      // A cache storage failure must not undo a successful server profile save.
    }
  }

  Future<void> _clearCommunityCache(SharedPreferences prefs) async {
    for (final key in prefs.getKeys().where(
      (key) => key.startsWith('community_v2:'),
    )) {
      await prefs.remove(key);
    }
    await prefs.remove('community_session_scope');
  }
}
