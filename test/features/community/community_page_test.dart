import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:mossly_mobile/core/theme.dart';
import 'package:mossly_mobile/features/community/pages/community_page.dart';
import 'package:mossly_mobile/features/community/pages/thread_form_page.dart';
import 'package:mossly_mobile/features/community/widgets/thread_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('PlusJakartaSans')..addFont(
          rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'),
        ))
        .load();
    await (FontLoader('RedHatDisplay')
          ..addFont(rootBundle.load('assets/fonts/RedHatDisplay-Variable.ttf')))
        .load();
    await (FontLoader('Roboto')..addFont(
          rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> mount(
    WidgetTester tester, {
    Future<http.Response> Function(http.Request)? handler,
    Size size = const Size(430, 930),
    double textScale = 1,
    GlobalKey? captureKey,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = Session();
    await session.signIn('test-token');
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/me/')) {
        return http.Response(jsonEncode(authorJson()), 200);
      }
      if (handler != null) return handler(request);
      if (request.url.path.endsWith('/replies/')) {
        return http.Response(jsonEncode(repliesJson()), 200);
      }
      if (request.url.path.endsWith('/threads/')) {
        return http.Response(jsonEncode(feedJson()), 200);
      }
      return http.Response(jsonEncode(threadJson(replies: 1)), 200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<Session>.value(value: session),
          Provider<ApiClient>.value(
            value: ApiClient(session, httpClient: client),
          ),
        ],
        child: MaterialApp(
          theme: buildMosslyTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: RepaintBoundary(key: captureKey, child: child!),
          ),
          home: const CommunityPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openThread(WidgetTester tester) async {
    if (find.text('Bawa tumbler').hitTestable().evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text('Bawa tumbler').hitTestable(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(find.text('Bawa tumbler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bawa tumbler'));
    await tester.pumpAndSettle();
  }

  testWidgets('author search debounces and clear resets the filter', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    await mount(
      tester,
      handler: (request) async {
        queries.add(request.url.queryParameters);
        return http.Response(jsonEncode(feedJson()), 200);
      },
    );
    await tester.enterText(find.byType(TextField), 'ele');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'eleazar');
    await tester.pump(const Duration(milliseconds: 399));
    expect(queries, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(queries, hasLength(2));
    expect(queries.last['author'], 'eleazar');
    expect(queries.last['page'], '1');
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(queries.last.containsKey('author'), isFalse);
  });

  testWidgets('composer posts directly and requires both title and body', (
    tester,
  ) async {
    var writes = 0;
    Map<String, dynamic>? sent;
    await mount(
      tester,
      handler: (request) async {
        if (request.method == 'POST') {
          writes++;
          sent = jsonDecode(request.body);
          return http.Response(jsonEncode(threadJson()), 201);
        }
        return http.Response(jsonEncode(feedJson()), 200);
      },
    );
    await tester.tap(find.text('Bagikan cerita'));
    await tester.pumpAndSettle();
    expect(find.byType(Stepper), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('publish-thread')))
          .onPressed,
      isNull,
    );
    expect(writes, 0);
    await tester.enterText(find.byType(TextFormField).at(0), ' Cerita baru ');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      ' Membawa botol sendiri. ',
    );
    await tester.pumpAndSettle();
    expect(writes, 0);
    await tester.tap(find.byKey(const ValueKey('publish-thread')));
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(sent, {
      'title': 'Cerita baru',
      'body': 'Membawa botol sendiri.',
      'category': 'general',
    });
    expect(find.byType(ThreadFormPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'like tap updates immediately, rolls back, and does not open detail',
    (tester) async {
      final response = Completer<http.Response>();
      var writes = 0;
      await mount(
        tester,
        handler: (request) async {
          if (request.method == 'POST') {
            writes++;
            return response.future;
          }
          return http.Response(jsonEncode(feedJson()), 200);
        },
      );
      await tester.ensureVisible(find.text('0 apresiasi'));
      await tester.tap(find.text('0 apresiasi'));
      await tester.pump();
      expect(find.text('1 apresiasi'), findsOneWidget);
      expect(find.text('Detail cerita'), findsNothing);
      expect(writes, 1);
      response.complete(http.Response('{"detail":"Failed"}', 500));
      await tester.pumpAndSettle();
      expect(find.text('0 apresiasi'), findsOneWidget);
      expect(
        find.text('Server sedang bermasalah. Silakan coba lagi nanti.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'composer preserves failed draft and blocks duplicate submissions',
    (tester) async {
      final firstResponse = Completer<http.Response>();
      var writes = 0;
      await mount(
        tester,
        handler: (request) async {
          if (request.method == 'POST') {
            writes++;
            return writes == 1
                ? firstResponse.future
                : http.Response(jsonEncode(threadJson()), 201);
          }
          return http.Response(jsonEncode(feedJson()), 200);
        },
      );
      await tester.tap(find.text('Bagikan cerita'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('thread-title')),
        'Cerita baru',
      );
      await tester.enterText(
        find.byKey(const ValueKey('thread-body')),
        'Bawa botol sendiri.',
      );
      await tester.pumpAndSettle();
      final publish = find.byKey(const ValueKey('publish-thread'));
      await tester.tap(publish);
      await tester.pump();
      expect(writes, 1);
      expect(tester.widget<FilledButton>(publish).onPressed, isNull);
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('close-thread-composer')),
            )
            .onPressed,
        isNull,
      );
      firstResponse.complete(http.Response('{}', 500));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('thread-body')))
            .controller!
            .text,
        'Bawa botol sendiri.',
      );
      expect(
        find.text('Server sedang bermasalah. Silakan coba lagi nanti.'),
        findsOneWidget,
      );
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(writes, 2);
      expect(find.byType(ThreadFormPage), findsNothing);
    },
  );

  testWidgets('closing a draft requires a decision and can return to editing', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('Bagikan cerita'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('thread-body')),
      'Draf ceritaku',
    );
    await tester.tap(find.byTooltip('Tutup composer'));
    await tester.pumpAndSettle();
    expect(find.text('Buang draf cerita?'), findsOneWidget);
    await tester.tap(find.text('Lanjut menulis'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('thread-body')))
          .controller!
          .text,
      'Draf ceritaku',
    );
    await tester.tap(find.byTooltip('Tutup composer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang draf'));
    await tester.pumpAndSettle();
    expect(find.byType(ThreadFormPage), findsNothing);
  });

  testWidgets(
    'composer is readable on phone and tablet and keeps Posting above keyboard',
    (tester) async {
      for (final (name, size, scale) in [
        ('composer-phone', const Size(390, 844), 1.0),
        ('composer-tablet', const Size(1100, 850), 1.0),
        ('composer-small', const Size(320, 740), 1.8),
      ]) {
        final key = GlobalKey();
        await mount(tester, size: size, textScale: scale, captureKey: key);
        if (name == 'composer-phone') {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final bitmap = await boundary.toImage();
            final bytes = await bitmap.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/community-qa/feed-phone.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            bitmap.dispose();
          });
        }
        await tester.tap(find.text('Bagikan cerita'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('thread-title')),
          'Langkah kecil, dampak baik',
        );
        await tester.enterText(
          find.byKey(const ValueKey('thread-body')),
          'Hari ini aku mulai membawa tumbler sendiri. Ternyata kebiasaan kecil ini gampang dilakukan, apalagi kalau disiapkan sejak malam.\n\nApa langkah kecil yang sedang kamu coba?',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('publish-thread')).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        if (name != 'composer-small') {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final bitmap = await boundary.toImage();
            final bytes = await bitmap.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/community-qa/$name.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            bitmap.dispose();
          });
        } else {
          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('publish-thread')).hitTestable(),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          tester.view.resetViewInsets();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'reply preserves draft on failure then refreshes list after success',
    (tester) async {
      var fail = true;
      var sent = false;
      await mount(
        tester,
        handler: (request) async {
          if (request.url.path.endsWith('/threads/')) {
            return http.Response(
              jsonEncode(
                feedJson(threads: [threadJson(replies: sent ? 1 : 0)]),
              ),
              200,
            );
          }
          if (request.url.path.endsWith('/replies/')) {
            if (request.method == 'POST') {
              if (fail) return http.Response('{"body":["Coba lagi"]}', 400);
              sent = true;
              return http.Response(
                jsonEncode(replyJson(body: 'Balasan baru')),
                201,
              );
            }
            return http.Response(
              jsonEncode(
                repliesJson(
                  replies: sent ? [replyJson(body: 'Balasan baru')] : [],
                ),
              ),
              200,
            );
          }
          return http.Response(
            jsonEncode(threadJson(replies: sent ? 1 : 0)),
            200,
          );
        },
      );
      await openThread(tester);
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), 'Balasan baru');
      await tester.ensureVisible(find.text('Kirim balasan'));
      await tester.tap(find.text('Kirim balasan'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Balasan baru',
      );
      fail = false;
      await tester.tap(find.text('Kirim balasan'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.text('Balasan baru'), findsOneWidget);
      expect(find.text('Obrolan yang bertumbuh · 1'), findsOneWidget);
    },
  );

  testWidgets(
    'owner can edit or delete only after explicit delete confirmation',
    (tester) async {
      var deleted = false;
      await mount(
        tester,
        handler: (request) async {
          if (request.method == 'DELETE') {
            deleted = true;
            return http.Response('', 204);
          }
          if (request.url.path.endsWith('/threads/')) {
            return http.Response(
              jsonEncode(feedJson(threads: deleted ? [] : null)),
              200,
            );
          }
          if (request.url.path.endsWith('/replies/')) {
            return http.Response(jsonEncode(repliesJson()), 200);
          }
          return http.Response(jsonEncode(threadJson()), 200);
        },
      );
      await openThread(tester);
      await tester.tap(find.byTooltip('Kelola cerita'));
      await tester.pumpAndSettle();
      expect(find.text('Edit cerita'), findsOneWidget);
      await tester.tap(find.text('Edit cerita'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'Bawa tumbler',
      );
      await tester.tap(find.byTooltip('Tutup composer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kelola cerita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus cerita'));
      await tester.pumpAndSettle();
      expect(deleted, isFalse);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(deleted, isFalse);
      await tester.tap(find.byTooltip('Kelola cerita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus cerita'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus cerita'));
      await tester.pumpAndSettle();
      expect(deleted, isTrue);
      expect(find.text('Belum ada cerita'), findsOneWidget);
    },
  );

  testWidgets('automatic achievement cannot be edited through owner menu', (
    tester,
  ) async {
    await mount(
      tester,
      handler: (request) async {
        if (request.url.path.endsWith('/replies/')) {
          return http.Response(jsonEncode(repliesJson()), 200);
        }
        final data = threadJson(auto: true);
        return http.Response(
          jsonEncode(
            request.url.path.endsWith('/threads/')
                ? feedJson(threads: [data])
                : data,
          ),
          200,
        );
      },
    );
    await openThread(tester);
    await tester.tap(find.byTooltip('Kelola cerita'));
    await tester.pumpAndSettle();
    expect(find.text('Edit cerita'), findsNothing);
    expect(find.text('Hapus cerita'), findsOneWidget);
  });

  testWidgets('other authors do not expose owner actions', (tester) async {
    await mount(
      tester,
      handler: (request) async {
        if (request.url.path.endsWith('/replies/')) {
          return http.Response(jsonEncode(repliesJson()), 200);
        }
        final data = threadJson(authorId: 2);
        return http.Response(
          jsonEncode(
            request.url.path.endsWith('/threads/')
                ? feedJson(threads: [data])
                : data,
          ),
          200,
        );
      },
    );
    await openThread(tester);
    expect(find.byTooltip('Kelola cerita'), findsNothing);
  });

  testWidgets('tablet opens detail alongside feed without pushing a route', (
    tester,
  ) async {
    final key = GlobalKey();
    await mount(tester, size: const Size(1200, 900), captureKey: key);
    await openThread(tester);
    expect(find.byType(ThreadCard), findsOneWidget);
    expect(find.text('Detail cerita'), findsOneWidget);
    expect(find.text('Setuju!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/community-qa/tablet.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });

  testWidgets('small phone and large text retain usable feed and detail', (
    tester,
  ) async {
    await mount(tester, size: const Size(320, 740), textScale: 1.8);
    await openThread(tester);
    await tester.scrollUntilVisible(
      find.text('Kirim balasan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline feed displays timestamp and disables writing', (
    tester,
  ) async {
    // Populate a snapshot using the same persistent login scope, then remount.
    final session = Session();
    await session.signIn('test-token');
    // Populate snapshots through the actual page network path.
    var offline = false;
    final network = MockClient((request) async {
      if (offline) throw http.ClientException('offline');
      if (request.url.path.endsWith('/auth/me/')) {
        return http.Response(jsonEncode(authorJson()), 200);
      }
      return http.Response(jsonEncode(feedJson()), 200);
    });
    addTearDown(network.close);
    Widget app(Key key) => MultiProvider(
      providers: [
        ChangeNotifierProvider<Session>.value(value: session),
        Provider<ApiClient>.value(
          value: ApiClient(session, httpClient: network),
        ),
      ],
      child: MaterialApp(home: CommunityPage(key: key)),
    );
    await tester.pumpWidget(app(const ValueKey('online')));
    await tester.pumpAndSettle();
    offline = true;
    await tester.pumpWidget(app(const ValueKey('offline')));
    await tester.pumpAndSettle();
    expect(
      find.text('Sedang offline · Menampilkan salinan tersimpan'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .onPressed,
      isNull,
    );
  });
}
