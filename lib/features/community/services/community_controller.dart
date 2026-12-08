import 'package:flutter/foundation.dart';

import '../models/community_feed.dart';
import '../models/community_thread.dart';
import 'community_cache.dart';
import 'community_service.dart';

/// Shared by feed and detail so optimistic changes have a single owner.
class CommunityController extends ChangeNotifier {
  CommunityController(this.service);
  final CommunityService service;
  final Map<int, CommunityThread> threads = {};
  final Set<int> pendingLikes = {};
  CommunityRead<CommunityFeed>? feed;
  Object? error;
  int? userId;
  bool loading = false;
  String category = '';
  String author = '';
  int page = 1;
  int _generation = 0;
  bool _disposed = false;
  final Map<int, int> _versions = {};

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadIdentity() async {
    try {
      userId = await service.getCurrentUserId();
      _emit();
    } catch (_) {
      /* Reading the community is still possible if profile fails. */
    }
  }

  void accept(CommunityThread thread) {
    threads[thread.id] = thread;
    _versions[thread.id] = (_versions[thread.id] ?? 0) + 1;
    _emit();
  }

  int versionOf(int id) => _versions[id] ?? 0;

  void acceptRead(CommunityThread thread, int version) {
    if (!pendingLikes.contains(thread.id) && versionOf(thread.id) == version) {
      accept(thread);
    }
  }

  Future<void> reload({String? category, String? author, int? page}) async {
    this.category = category ?? this.category;
    this.author = author ?? this.author;
    this.page = page ?? this.page;
    final generation = ++_generation;
    final versions = Map<int, int>.of(_versions);
    loading = true;
    error = null;
    _emit();
    try {
      final next = await service.readFeed(
        category: this.category,
        author: this.author,
        page: this.page,
      );
      if (_disposed || generation != _generation) return;
      feed = next;
      for (final thread in next.data.threads) {
        if (!pendingLikes.contains(thread.id) &&
            _versions[thread.id] == versions[thread.id]) {
          threads[thread.id] = thread;
        }
      }
    } catch (e) {
      if (generation != _generation || _disposed) return;
      error = e;
      feed = null;
    } finally {
      if (generation == _generation && !_disposed) {
        loading = false;
        _emit();
      }
    }
  }

  Future<void> toggleLike(int id) async {
    final before = threads[id];
    if (before == null || pendingLikes.contains(id)) return;
    pendingLikes.add(id);
    accept(
      before.copyWith(
        isLiked: !before.isLiked,
        likeCount: before.likeCount + (before.isLiked ? -1 : 1),
      ),
    );
    try {
      final confirmed = await service.setLiked(id, !before.isLiked);
      accept(
        (threads[id] ?? confirmed).copyWith(
          isLiked: confirmed.isLiked,
          likeCount: confirmed.likeCount,
        ),
      );
    } catch (_) {
      accept(
        (threads[id] ?? before).copyWith(
          isLiked: before.isLiked,
          likeCount: before.likeCount,
        ),
      );
      rethrow;
    } finally {
      pendingLikes.remove(id);
      _emit();
    }
  }

  void remove(int id) {
    threads.remove(id);
    _versions[id] = (_versions[id] ?? 0) + 1;
    _emit();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
