import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/app.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:mossly_mobile/features/community/models/community_thread.dart';
import 'package:mossly_mobile/features/community/widgets/thread_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _signedInUser = {
  'id': 11,
  'username': 'pembaca',
  'email': 'pembaca@example.test',
  'display_name': 'Nama Pembaca',
  'is_onboarded': true,
  'avatar': 'sprout',
};

const _author = {
  'id': 22,
  'username': 'penulis',
  'display_name': 'Nama Penulis',
  'avatar': 'leaf',
};

Map<String, dynamic> _thread({Map<String, dynamic> author = _author}) => {
  'id': 77,
  'title': 'Cerita milik penulis',
  'body': 'Satu langkah kecil untuk lingkungan.',
  'category': 'tips',
  'author': author,
  'is_auto_post': false,
  'created_at': '2026-12-07T08:00:00Z',
  'updated_at': '2026-12-07T08:00:00Z',
  'like_count': 0,
  'reply_count': 0,
  'is_liked': false,
};

http.Response _json(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Feed dan detail memakai identitas penulis, bukan akun pembaca', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 930);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = Session();
    await session.signIn('reader-token');
    var detailRequests = 0;
    var authorUpdated = false;
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Token reader-token');
      switch (request.url.path) {
        case '/api/v1/auth/me/':
          return _json(_signedInUser);
        case '/api/v1/community/threads/':
          return _json({
            'category': '',
            'results': [_thread()],
            'pagination': {
              'page': 1,
              'total_pages': 1,
              'has_next': false,
              'has_previous': false,
            },
          });
        case '/api/v1/community/threads/77/':
          detailRequests++;
          return _json(
            _thread(
              author: authorUpdated
                  ? {
                      ..._author,
                      'display_name': 'Nama Diperbarui',
                      'avatar': 'tree',
                    }
                  : _author,
            ),
          );
        case '/api/v1/community/threads/77/replies/':
          return _json({
            'results': [],
            'pagination': {
              'page': 1,
              'total_pages': 1,
              'has_next': false,
              'has_previous': false,
            },
          });
        default:
          // Request modul lain tidak termasuk pemeriksaan identitas ini.
          return _json({'detail': 'Outside Community identity test'}, 404);
      }
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MosslyApp(
        session: session,
        apiClient: ApiClient(session, httpClient: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.forum_outlined));
    await tester.pumpAndSettle();

    final card = tester.widget<ThreadCard>(find.byType(ThreadCard));
    expect(card.thread.author.id, 22);
    expect(find.text('Nama Penulis'), findsOneWidget);
    expect(find.textContaining('@penulis', findRichText: true), findsOneWidget);
    expect(find.text('Nama Pembaca'), findsNothing);
    expect(find.textContaining('@pembaca', findRichText: true), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ThreadAuthorHeader),
        matching: find.byIcon(Icons.eco_outlined),
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Cerita milik penulis').hitTestable(),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Cerita milik penulis').hitTestable());
    await tester.pumpAndSettle();

    expect(detailRequests, 1);
    expect(find.widgetWithText(AppBar, 'Detail cerita'), findsOneWidget);
    final header = tester.widget<ThreadAuthorHeader>(
      find.byType(ThreadAuthorHeader),
    );
    expect(header.thread.author.id, 22);
    expect(find.text('Nama Penulis'), findsOneWidget);
    expect(find.textContaining('@penulis', findRichText: true), findsOneWidget);
    expect(find.text('Nama Pembaca'), findsNothing);
    expect(find.byTooltip('Kelola cerita'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ThreadAuthorHeader),
        matching: find.byIcon(Icons.eco_outlined),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    authorUpdated = true;
    await tester.tap(find.byTooltip('Muat ulang cerita'));
    await tester.pumpAndSettle();
    expect(detailRequests, 2);
    expect(find.text('Nama Diperbarui'), findsOneWidget);
    expect(find.text('Nama Penulis'), findsNothing);
    expect(find.textContaining('@penulis', findRichText: true), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ThreadAuthorHeader),
        matching: find.byIcon(Icons.park_outlined),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  const avatarIcons = {
    'sprout': Icons.spa_outlined,
    'leaf': Icons.eco_outlined,
    'tree': Icons.park_outlined,
  };
  for (final entry in avatarIcons.entries) {
    testWidgets('Avatar ${entry.key} sesuai preferensi penulis', (
      tester,
    ) async {
      final thread = CommunityThread.fromJson(
        _thread(author: {..._author, 'avatar': entry.key}),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ThreadAuthorHeader(thread: thread)),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(CommunityAuthorHeader),
          matching: find.byIcon(entry.value),
        ),
        findsOneWidget,
      );
      expect(find.text('Nama Penulis'), findsOneWidget);
    });
  }

  testWidgets('Nama tampilan kosong memakai username penulis', (tester) async {
    final thread = CommunityThread.fromJson(
      _thread(author: {..._author, 'display_name': '   '}),
    );
    expect(thread.author.id, 22);
    expect(thread.author.displayName, 'penulis');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ThreadAuthorHeader(thread: thread)),
      ),
    );
    expect(find.text('penulis'), findsOneWidget);
    expect(find.textContaining('@penulis', findRichText: true), findsOneWidget);
  });
}
