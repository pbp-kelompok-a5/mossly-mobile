import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:mossly_mobile/features/community/models/community_thread.dart';
import 'package:mossly_mobile/features/community/services/community_cache.dart';
import 'package:mossly_mobile/features/community/services/community_controller.dart';
import 'package:mossly_mobile/features/community/services/community_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'a deleted thread remains a not-found error rather than a missing feature',
    () async {
      final client = MockClient((_) async => http.Response('{}', 404));
      addTearDown(client.close);
      final service = CommunityService(
        ApiClient(Session(), httpClient: client),
      );
      await expectLater(
        service.setLiked(1, true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    },
  );

  test(
    'read-only or outdated backend reports unavailable features clearly',
    () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/threads/1/')) {
          return http.Response(jsonEncode(threadJson()), 200);
        }
        return http.Response(
          '{}',
          request.url.path.endsWith('/threads/') ? 405 : 404,
        );
      });
      addTearDown(client.close);
      final service = CommunityService(
        ApiClient(Session(), httpClient: client),
      );
      await expectLater(
        service.saveThread(title: 'Judul', body: 'Isi', category: 'general'),
        throwsA(
          isA<CommunityException>().having(
            (e) => e.message,
            'message',
            contains('publikasi cerita belum tersedia'),
          ),
        ),
      );
      await expectLater(
        service.setLiked(1, true),
        throwsA(
          isA<CommunityException>().having(
            (e) => e.message,
            'message',
            contains('Fitur apresiasi belum tersedia'),
          ),
        ),
      );
      await expectLater(
        service.readReplies(1),
        throwsA(
          isA<CommunityException>().having(
            (e) => e.message,
            'message',
            contains('Fitur balasan belum tersedia'),
          ),
        ),
      );
    },
  );

  test(
    'CRUD, reply and idempotent like use token JSON API contracts',
    () async {
      final session = Session();
      await session.signIn('test-token');
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        expect(request.headers['Authorization'], 'Token test-token');
        if (request.method == 'DELETE') return http.Response('', 204);
        return http.Response(
          jsonEncode(
            request.url.path.endsWith('/replies/') ? replyJson() : threadJson(),
          ),
          200,
        );
      });
      addTearDown(client.close);
      final service = CommunityService(ApiClient(session, httpClient: client));
      await service.saveThread(
        title: ' Tumbler ',
        body: ' Isi ',
        category: 'tips',
      );
      await service.saveThread(
        id: 1,
        title: 'Edit',
        body: 'Isi',
        category: 'general',
      );
      await service.reply(1, ' Setuju ');
      await service.setLiked(1, true);
      await service.deleteThread(1);
      expect(requests.map((r) => r.method), [
        'POST',
        'PATCH',
        'POST',
        'POST',
        'DELETE',
      ]);
      expect(jsonDecode(requests[0].body), {
        'title': 'Tumbler',
        'body': 'Isi',
        'category': 'tips',
      });
      expect(jsonDecode(requests[2].body), {'body': 'Setuju'});
      expect(jsonDecode(requests[3].body), {'is_liked': true});
      expect(requests[2].url.path, '/api/v1/community/threads/1/replies/');
    },
  );

  test(
    'feed survives restart and network failure but never masks 401 or 404',
    () async {
      final session = Session();
      await session.signIn('test-token');
      var mode = 200;
      final client = MockClient((_) async {
        if (mode == 0) throw http.ClientException('offline');
        return http.Response(
          jsonEncode(mode == 200 ? feedJson() : {'detail': 'Denied'}),
          mode,
        );
      });
      addTearDown(client.close);
      CommunityService service(Session s) => CommunityService(
        ApiClient(s, httpClient: client),
        cache: CommunityCache(s.communityCacheScope!),
      );
      expect((await service(session).readFeed()).offline, isFalse);
      final restored = Session();
      await restored.load();
      expect(restored.communityCacheScope, session.communityCacheScope);
      mode = 0;
      expect(
        (await service(restored).readFeed()).data.threads.single.title,
        'Bawa tumbler',
      );
      expect((await service(restored).readFeed()).offline, isTrue);
      for (final status in [401, 403, 404]) {
        await restored.signIn('test-token');
        final active = service(restored);
        mode = 200;
        await active.readFeed();
        mode = status;
        await expectLater(
          active.readFeed(),
          throwsA(isA<ApiException>()),
        );
        expect(restored.isLoggedIn, status != 401);
        mode = 0;
        await expectLater(
          active.readFeed(),
          throwsA(isA<CommunityException>()),
        );
      }
    },
  );

  test(
    'logout rotates cache scope and late requests cannot recreate old data',
    () async {
      final session = Session();
      await session.signIn('first-token');
      final scope = session.communityCacheScope!;
      final cache = CommunityCache(
        scope,
        isActive: () => session.communityCacheScope == scope,
      );
      await cache.write('feed', feedJson());
      await session.signOut();
      await cache.write('late', feedJson());
      await session.signIn('second-token');
      expect(session.communityCacheScope, isNot(scope));
      expect(await cache.read('feed'), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().any((key) => key.contains(scope)), isFalse);
    },
  );

  test(
    'cache is bounded, expires after seven days and isolates namespaces',
    () async {
      final cache = CommunityCache('first');
      for (var i = 0; i < 42; i++) {
        await cache.write('page$i', feedJson());
      }
      expect(await cache.read('page0'), isNull);
      expect(await cache.read('page41'), isNotNull);
      expect(await CommunityCache('second').read('page41'), isNull);
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().single;
      final entries = jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;
      entries['page41']['saved_at'] = '2020-01-01T00:00:00Z';
      await prefs.setString(key, jsonEncode(entries));
      expect(await cache.read('page41'), isNull);
    },
  );

  test('optimistic like is immediate, ignores repeated taps and rolls back on error', () async {
    final response = Completer<http.Response>();
    var calls = 0;
    final client = MockClient((_) {
      calls++;
      return response.future;
    });
    addTearDown(client.close);
    final controller = CommunityController(
      CommunityService(ApiClient(Session(), httpClient: client)),
    );
    addTearDown(controller.dispose);
    controller.accept(CommunityThread.fromJson(threadJson()));
    final pending = controller.toggleLike(1);
    expect(controller.threads[1]!.isLiked, isTrue);
    expect(controller.threads[1]!.likeCount, 1);
    await controller.toggleLike(1);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    final assertion = expectLater(pending, throwsA(isA<ApiException>()));
    response.complete(http.Response('{"detail":"Rate limited"}', 429));
    await assertion;
    expect(controller.threads[1]!.isLiked, isFalse);
    expect(controller.threads[1]!.likeCount, 0);
    expect(controller.pendingLikes, isEmpty);
  });

  test('older filter response cannot replace latest results', () async {
    final older = Completer<http.Response>();
    final newer = Completer<http.Response>();
    final client = MockClient(
      (request) => request.url.queryParameters['author'] == 'old'
          ? older.future
          : newer.future,
    );
    addTearDown(client.close);
    final controller = CommunityController(
      CommunityService(ApiClient(Session(), httpClient: client)),
    );
    addTearDown(controller.dispose);
    final first = controller.reload(author: 'old');
    final second = controller.reload(author: 'new');
    newer.complete(
      http.Response(
        jsonEncode(feedJson(threads: [threadJson(id: 2, title: 'Terbaru')])),
        200,
      ),
    );
    await second;
    older.complete(http.Response(jsonEncode(feedJson()), 200));
    await first;
    expect(controller.feed!.data.threads.single.id, 2);
    expect(controller.author, 'new');
  });

  test(
    'stale feed and detail cannot undo a confirmed optimistic like',
    () async {
      final stale = Completer<http.Response>();
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode(threadJson(liked: true, likes: 1)),
            200,
          );
        }
        return stale.future;
      });
      addTearDown(client.close);
      final controller = CommunityController(
        CommunityService(ApiClient(Session(), httpClient: client)),
      );
      addTearDown(controller.dispose);
      controller.accept(CommunityThread.fromJson(threadJson()));
      final version = controller.versionOf(1);
      final feed = controller.reload();
      await controller.toggleLike(1);
      stale.complete(http.Response(jsonEncode(feedJson()), 200));
      await feed;
      controller.acceptRead(CommunityThread.fromJson(threadJson()), version);
      expect(controller.threads[1]!.isLiked, isTrue);
    },
  );

  test(
    'read started during mutation cannot overwrite confirmed offline state',
    () async {
      final like = Completer<http.Response>();
      final stale = Completer<http.Response>();
      var mode = 'initial';
      final client = MockClient((request) async {
        if (request.method == 'POST') return like.future;
        if (mode == 'initial') {
          return http.Response(jsonEncode(feedJson()), 200);
        }
        if (mode == 'offline') throw http.ClientException('offline');
        return stale.future;
      });
      addTearDown(client.close);
      final service = CommunityService(
        ApiClient(Session(), httpClient: client),
        cache: CommunityCache('concurrent'),
      );
      await service.readFeed();
      final mutation = service.setLiked(1, true);
      mode = 'stale';
      final read = service.readFeed();
      like.complete(
        http.Response(jsonEncode(threadJson(liked: true, likes: 1)), 200),
      );
      await mutation;
      stale.complete(http.Response(jsonEncode(feedJson()), 200));
      await read;
      mode = 'offline';
      expect((await service.readFeed()).data.threads.single.isLiked, isTrue);
    },
  );

  test(
    'confirmed likes update offline feed without discarding other cached pages',
    () async {
      var offline = false;
      final cache = CommunityCache('likes');
      final client = MockClient((request) async {
        if (offline) throw http.ClientException('offline');
        return http.Response(
          jsonEncode(
            request.method == 'POST'
                ? threadJson(liked: true, likes: 1)
                : feedJson(),
          ),
          200,
        );
      });
      addTearDown(client.close);
      final service = CommunityService(
        ApiClient(Session(), httpClient: client),
        cache: cache,
      );
      await service.readFeed();
      await service.setLiked(1, true);
      offline = true;
      final saved = await service.readFeed();
      expect(saved.offline, isTrue);
      expect(saved.data.threads.single.isLiked, isTrue);
      expect(saved.data.threads.single.likeCount, 1);
    },
  );
}
