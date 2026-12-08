import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/api_client.dart';
import '../models/community_feed.dart';
import '../models/community_reply.dart';
import '../models/community_thread.dart';
import 'community_cache.dart';

class CommunityException implements Exception {
  const CommunityException(this.message);
  final String message;
}

class CommunityService {
  CommunityService(this._api, {this.cache});
  final ApiClient _api;
  final CommunityCache? cache;
  static const _timeout = Duration(seconds: 20);
  int _revision = 0;

  Future<CommunityAuthor> getCurrentAuthor() async {
    final data = await _object(_api.get('/auth/me/'));
    return CommunityAuthor.fromJson({
      ...data,
      'display_name': data['display_name'] ?? data['username'],
      'avatar': data['avatar'] ?? 'sprout',
    });
  }

  Future<int> getCurrentUserId() async {
    final data = await _object(_api.get('/auth/me/'));
    if (data['id'] is! int) throw const FormatException();
    return data['id'] as int;
  }

  Future<CommunityRead<CommunityFeed>> readFeed({
    String category = '',
    String author = '',
    int page = 1,
  }) => _read(
    '/community/threads/',
    CommunityFeed.fromJson,
    query: {
      if (category.isNotEmpty) 'category': category,
      if (author.trim().isNotEmpty) 'author': author.trim(),
      'page': page,
    },
  );

  Future<CommunityFeed> getThreads({
    String category = '',
    String author = '',
    int page = 1,
  }) async =>
      (await readFeed(category: category, author: author, page: page)).data;

  Future<CommunityRead<CommunityThread>> readThread(int id) =>
      _read('/community/threads/$id/', CommunityThread.fromJson);
  Future<CommunityThread> getThread(int id) async =>
      (await readThread(id)).data;

  Future<CommunityRead<CommunityReplies>> readReplies(int id, {int page = 1}) =>
      _read(
        '/community/threads/$id/replies/',
        CommunityReplies.fromJson,
        query: {'page': page},
        feature: 'balasan',
        threadId: id,
      );

  Future<CommunityThread> saveThread({
    int? id,
    required String title,
    required String body,
    required String category,
  }) async {
    _revision++;
    final payload = {
      'title': title.trim(),
      'body': body.trim(),
      'category': category,
    };
    final data = await _object(
      id == null
          ? _api.post('/community/threads/', body: payload)
          : _api.patch('/community/threads/$id/', body: payload),
      feature: id == null ? 'publikasi cerita' : 'edit cerita',
      threadId: id,
    );
    _revision++;
    final thread = CommunityThread.fromJson(data);
    await cache?.clear();
    await cache?.write('/community/threads/${thread.id}/:{}', data);
    return thread;
  }

  Future<void> deleteThread(int id) async {
    _revision++;
    await _api.delete('/community/threads/$id/').timeout(_timeout);
    _revision++;
    await cache?.clear();
  }

  /// Desired state is idempotent, unlike a toggle retried after a timeout.
  Future<CommunityThread> setLiked(int id, bool liked) async {
    _revision++;
    final data = await _object(
      _api.post('/community/threads/$id/like/', body: {'is_liked': liked}),
      feature: 'apresiasi',
      threadId: id,
    );
    _revision++;
    final thread = CommunityThread.fromJson(data);
    await cache?.updateThread(data);
    await cache?.write('/community/threads/$id/:{}', data);
    return thread;
  }

  Future<CommunityReply> reply(int id, String body) async {
    _revision++;
    final data = await _object(
      _api.post('/community/threads/$id/replies/', body: {'body': body.trim()}),
      feature: 'balasan',
      threadId: id,
    );
    _revision++;
    final reply = CommunityReply.fromJson(data);
    await cache?.clear();
    return reply;
  }

  Future<Map<String, dynamic>> _object(
    Future<dynamic> request, {
    String? feature,
    int? threadId,
  }) async {
    dynamic data;
    try {
      data = await request.timeout(_timeout);
    } on ApiException catch (error) {
      if (feature != null && error.statusCode == 405) {
        throw CommunityException(
          'Fitur $feature belum tersedia di server yang terhubung.',
        );
      }
      if (feature != null && error.statusCode == 404) {
        if (threadId != null) {
          // Verify existence without retrying the failed mutation.
          await _api.get('/community/threads/$threadId/').timeout(_timeout);
        }
        throw CommunityException(
          'Fitur $feature belum tersedia di server yang terhubung.',
        );
      }
      rethrow;
    }
    if (data is! Map<String, dynamic>) throw const FormatException();
    return data;
  }

  Future<CommunityRead<T>> _read<T>(
    String path,
    T Function(Map<String, dynamic>) decode, {
    Map<String, dynamic>? query,
    String? feature,
    int? threadId,
  }) async {
    final key = '$path:${jsonEncode(query ?? {})}';
    final revision = _revision;
    try {
      final data = await _object(
        _api.get(path, query: query),
        feature: feature,
        threadId: threadId,
      );
      final result = decode(data);
      if (revision == _revision) await cache?.write(key, data);
      return CommunityRead(result, savedAt: DateTime.now());
    } on http.ClientException {
      return _offline(key, decode);
    } on TimeoutException {
      return _offline(key, decode);
    } on ApiException catch (error) {
      if ([401, 403, 404].contains(error.statusCode)) await cache?.clear();
      rethrow;
    }
  }

  Future<CommunityRead<T>> _offline<T>(
    String key,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final saved = await cache?.read(key);
    if (saved != null) {
      try {
        return CommunityRead(
          decode(saved.data),
          savedAt: saved.savedAt,
          offline: true,
        );
      } on FormatException {
        /* Invalid snapshots cannot be displayed. */
      }
    }
    throw const CommunityException(
      'Tidak dapat terhubung dan belum ada salinan tersimpan. Periksa koneksi lalu coba lagi.',
    );
  }
}

String communityErrorMessage(Object error) {
  if (error is CommunityException) return error.message;
  if (error is TimeoutException) {
    return 'Server belum merespons. Muat ulang sebelum mencoba kembali.';
  }
  if (error is http.ClientException) {
    return 'Tidak dapat terhubung. Periksa koneksi lalu coba lagi.';
  }
  if (error is FormatException) {
    return 'Data komunitas tidak valid. Silakan muat ulang.';
  }
  if (error is ApiException) {
    if (error.statusCode == 401) {
      return 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
    }
    if (error.statusCode == 403) {
      return 'Kamu tidak memiliki izin untuk tindakan ini.';
    }
    if (error.statusCode == 404) {
      return 'Cerita atau halaman ini sudah tidak tersedia.';
    }
    if (error.statusCode == 405) {
      return 'Layanan ini belum tersedia di server. Silakan coba lagi nanti.';
    }
    if (error.statusCode == 429) {
      return 'Terlalu banyak permintaan. Coba lagi sebentar lagi.';
    }
    if (error.statusCode >= 500) {
      return 'Server sedang bermasalah. Silakan coba lagi nanti.';
    }
    if (error.body is Map) {
      final body = error.body as Map;
      final messages = <String>[
        for (final key in [
          'title',
          'body',
          'category',
          'author',
          'page',
          'detail',
          'non_field_errors',
        ])
          if (body[key] is List)
            ...(body[key] as List).whereType<String>()
          else if (body[key] is String)
            body[key] as String,
      ];
      if (messages.isNotEmpty) return messages.join('\n');
    }
  }
  return 'Tindakan belum berhasil. Silakan coba lagi.';
}
