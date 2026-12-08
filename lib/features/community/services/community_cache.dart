import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config.dart';

class CommunityRead<T> {
  const CommunityRead(this.data, {required this.savedAt, this.offline = false});
  final T data;
  final DateTime savedAt;
  final bool offline;
}

/// Explicit local snapshots, bounded to 40 pages and seven days per login.
/// HTTP errors (especially 401/403/404) must never fall back to these snapshots.
class CommunityCache {
  CommunityCache(this.scope, {this.isActive});
  final String scope;
  final bool Function()? isActive;
  String get _key =>
      'community_v2:${Uri.encodeComponent(AppConfig.baseUrl)}:$scope';
  Future<void> _queue = Future.value();

  Future<Map<String, dynamic>> _entries() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final value = jsonDecode(prefs.getString(_key) ?? '{}');
      return value is Map<String, dynamic> ? value : {};
    } on FormatException {
      return {};
    }
  }

  Future<CommunityRead<Map<String, dynamic>>?> read(String key) async {
    await _queue;
    if (isActive?.call() == false) return null;
    final entry = (await _entries())[key];
    if (entry is! Map<String, dynamic>) return null;
    final stamp = entry['saved_at'];
    final date = stamp is String ? DateTime.tryParse(stamp) : null;
    final data = entry['data'];
    if (date == null ||
        data is! Map<String, dynamic> ||
        DateTime.now().difference(date) > const Duration(days: 7)) {
      return null;
    }
    return CommunityRead(data, savedAt: date, offline: true);
  }

  Future<void> write(String key, Map<String, dynamic> data) =>
      _serialize(() async {
        final entries = await _entries();
        entries.remove(key);
        entries[key] = {
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'data': data,
        };
        while (entries.length > 40) {
          entries.remove(entries.keys.first);
        }
        if (isActive?.call() == false) return;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, jsonEncode(entries));
      });

  Future<void> clear() => _serialize(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  });

  /// Reconcile both detail and all cached feed pages without discarding them.
  Future<void> updateThread(Map<String, dynamic> thread) =>
      _serialize(() async {
        final entries = await _entries();
        for (final value in entries.values) {
          if (value is! Map<String, dynamic>) continue;
          final data = value['data'];
          if (data is! Map<String, dynamic>) continue;
          if (data['id'] == thread['id']) value['data'] = thread;
          final rows = data['results'];
          if (rows is List) {
            for (var i = 0; i < rows.length; i++) {
              final row = rows[i];
              if (row is Map &&
                  row['id'] == thread['id'] &&
                  row.containsKey('title')) {
                rows[i] = thread;
              }
            }
          }
        }
        if (isActive?.call() == false) return;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, jsonEncode(entries));
      });

  Future<void> _serialize(Future<void> Function() action) {
    final next = _queue.then((_) async {
      if (isActive?.call() != false) await action();
    });
    // Storage failure must not turn a successful server mutation into a failure.
    _queue = next.catchError((Object _) {});
    return _queue;
  }
}
