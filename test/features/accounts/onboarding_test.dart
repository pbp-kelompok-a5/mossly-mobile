import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/app.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

const incompleteUser = {
  'id': 7,
  'username': 'baru',
  'email': 'baru@example.test',
  'display_name': 'Nama Baru',
  'umur': 18,
  'is_onboarded': false,
  'avatar': 'sprout',
  'primary_mode': null,
  'focus_areas': <String>[],
  'share_achievements': true,
};
const modes = {
  'modes': [
    {'id': 3, 'code': 'jalan', 'name': 'Jalan kaki'},
    {'id': 9, 'code': 'bus', 'name': 'Bus'},
  ],
};

http.Response jsonResponse(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Session> mount(
    WidgetTester tester,
    Future<http.Response> Function(http.Request) handler, {
    bool restored = false,
  }) async {
    final session = Session();
    if (restored) {
      SharedPreferences.setMockInitialValues({'auth_token': 'saved-token'});
      await session.load();
    } else {
      await session.signIn('saved-token');
    }
    final client = MockClient((request) async {
      if (!request.url.path.startsWith('/api/v1/auth/') &&
          request.url.path != '/api/v1/carbon/modes/') {
        return http.Response('{"detail":"Outside Accounts test"}', 404);
      }
      expect(request.headers['Authorization'], 'Token saved-token');
      return handler(request);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MosslyApp(
        session: session,
        apiClient: ApiClient(session, httpClient: client),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.widgetWithText(
      FilledButton,
      'Selesai, mulai perjalanan',
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Sesi dipulihkan diarahkan ke onboarding; preferensi disimpan sebelum home',
    (tester) async {
      var saves = 0;
      await mount(tester, (request) async {
        switch (request.url.path) {
          case '/api/v1/auth/me/':
            return jsonResponse(incompleteUser);
          case '/api/v1/carbon/modes/':
            return jsonResponse(modes);
          case '/api/v1/auth/onboarding/':
            saves++;
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {
              'avatar': 'leaf',
              'primary_mode': 9,
              'focus_areas': ['energi'],
              'share_achievements': false,
            });
            return jsonResponse({
              ...incompleteUser,
              'is_onboarded': true,
              'avatar': 'leaf',
              'primary_mode': (modes['modes'] as List)[1],
              'focus_areas': ['energi'],
              'share_achievements': false,
            });
          default:
            fail('Unexpected path: ${request.url.path}');
        }
      }, restored: true);
      expect(find.text('Langkah awalmu'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.ensureVisible(find.text('Daun'));
      await tester.tap(find.text('Daun'));
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bus').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Energi'));
      await tester.tap(find.text('Energi'));
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await submit(tester);
      expect(saves, 1);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Langkah awalmu'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Langkah awalmu'), findsNothing);
    },
  );

  testWidgets('Moda dan fokus boleh kosong; server gagal dapat dicoba ulang', (
    tester,
  ) async {
    var attempts = 0;
    await mount(tester, (request) async {
      if (request.url.path.endsWith('/me/')) {
        return jsonResponse(incompleteUser);
      }
      if (request.url.path.endsWith('/modes/')) {
        return jsonResponse({'modes': []});
      }
      attempts++;
      expect(jsonDecode(request.body), {
        'avatar': 'sprout',
        'primary_mode': null,
        'focus_areas': [],
        'share_achievements': true,
      });
      return attempts == 1
          ? jsonResponse({'detail': 'Unavailable'}, 500)
          : jsonResponse({...incompleteUser, 'is_onboarded': true});
    });
    await submit(tester);
    expect(
      find.text('Server sedang bermasalah. Silakan coba lagi nanti.'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
    await submit(tester);
    expect(attempts, 2);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets(
    'Pilihan transportasi gagal bisa dimuat ulang tanpa melewati onboarding',
    (tester) async {
      var attempts = 0;
      await mount(tester, (request) async {
        if (request.url.path.endsWith('/me/')) {
          return jsonResponse(incompleteUser);
        }
        attempts++;
        return attempts == 1 ? jsonResponse({}, 500) : jsonResponse(modes);
      });
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.ensureVisible(find.text('Muat ulang transportasi'));
      await tester.tap(find.text('Muat ulang transportasi'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
    },
  );

  testWidgets('Akun selesai onboarding langsung masuk home', (tester) async {
    var requests = 0;
    await mount(tester, (request) async {
      requests++;
      expect(request.url.path, '/api/v1/auth/me/');
      return jsonResponse({...incompleteUser, 'is_onboarded': true});
    });
    expect(requests, 1);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Respons profil tanpa status onboarding tidak membuka home', (
    tester,
  ) async {
    final data = {...incompleteUser}..remove('is_onboarded');
    await mount(tester, (_) async => jsonResponse(data));
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      find.text('Respons profil tidak valid. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Keluar dari akun'), findsOneWidget);
  });

  for (final status in [200, 401, 404]) {
    testWidgets(
      'Simpan dengan respons $status tidak melewati onboarding jika tidak sah',
      (tester) async {
        final session = await mount(tester, (request) async {
          if (request.url.path.endsWith('/me/')) {
            return jsonResponse(incompleteUser);
          }
          if (request.url.path.endsWith('/modes/')) return jsonResponse(modes);
          return jsonResponse(incompleteUser, status);
        });
        await submit(tester);
        expect(find.byType(NavigationBar), findsNothing);
        if (status == 401) {
          expect(session.isLoggedIn, false);
          expect(find.text('Masuk'), findsOneWidget);
        } else {
          expect(session.isLoggedIn, true);
          expect(
            find.text(
              status == 404
                  ? 'Layanan onboarding belum tersedia. Silakan coba lagi nanti.'
                  : 'Respons onboarding tidak valid. Silakan coba lagi.',
            ),
            findsOneWidget,
          );
        }
      },
    );
  }

  testWidgets('Simpan hanya sekali saat loading dan field dinonaktifkan', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var saves = 0;
    await mount(tester, (request) async {
      if (request.url.path.endsWith('/me/')) {
        return jsonResponse(incompleteUser);
      }
      if (request.url.path.endsWith('/modes/')) return jsonResponse(modes);
      saves++;
      return pending.future;
    });
    final button = find.widgetWithText(
      FilledButton,
      'Selesai, mulai perjalanan',
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    expect(saves, 1);
    pending.complete(jsonResponse({...incompleteUser, 'is_onboarded': true}));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets(
    'Onboarding dapat di-scroll pada layar kecil dan logout membersihkan sesi',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = await mount(tester, (request) async {
        if (request.url.path.endsWith('/me/')) {
          return jsonResponse(incompleteUser);
        }
        if (request.url.path.endsWith('/modes/')) return jsonResponse(modes);
        expect(request.url.path, '/api/v1/auth/logout/');
        return http.Response('', 204);
      });
      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      expect(session.isLoggedIn, false);
      final reopened = Session();
      await reopened.load();
      expect(reopened.isLoggedIn, false);
    },
  );
}
