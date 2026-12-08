import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/app.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

const profile = {
  'id': 7,
  'username': 'pemilik',
  'email': 'owner@example.test',
  'display_name': 'Nama Awal',
  'umur': 18,
  'is_onboarded': true,
  'avatar': 'leaf',
  'focus_areas': ['energi'],
  'share_achievements': false,
  'primary_mode': {'id': 9, 'code': 'bus', 'name': 'Bus'},
};
const transportModes = {
  'modes': [
    {'id': 3, 'code': 'jalan', 'name': 'Jalan kaki'},
    {'id': 9, 'code': 'bus', 'name': 'Bus'},
  ],
};

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Session> mount(
    WidgetTester tester,
    Future<http.Response> Function(http.Request) handler,
  ) async {
    final session = Session();
    await session.signIn('profile-token');
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Token profile-token');
      if (request.url.path.startsWith('/api/v1/auth/') ||
          request.url.path == '/api/v1/carbon/modes/') {
        return handler(request);
      }
      return jsonResponse({'detail': 'Outside profile test'}, 404);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MosslyApp(
        session: session,
        apiClient: ApiClient(session, httpClient: client),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> tapText(WidgetTester tester, String label) async {
    final target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> name(WidgetTester tester, String value) async {
    final field = find.widgetWithText(TextFormField, 'Nama tampilan');
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Profil menampilkan avatar dan preferensi; edit tersimpan lalu dapat dimuat ulang',
    (tester) async {
      var current = Map<String, dynamic>.from(profile);
      var saves = 0;
      final session = await mount(tester, (request) async {
        if (request.url.path.endsWith('/modes/')) {
          return jsonResponse(transportModes);
        }
        if (request.method == 'PATCH') {
          saves++;
          expect(request.url.path, '/api/v1/auth/me/');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {
            'display_name': 'Nama Baru',
            'avatar': 'tree',
            'primary_mode': null,
            'focus_areas': ['sampah'],
            'share_achievements': true,
          });
          current = {...current, ...body};
        }
        return jsonResponse(current);
      });
      expect(find.text('Nama Awal'), findsOneWidget);
      expect(find.bySemanticsLabel('Avatar Daun'), findsOneWidget);
      expect(find.text('Moda transportasi utama: Bus'), findsOneWidget);
      expect(find.text('Area fokus: Energi'), findsOneWidget);
      await tapText(tester, 'Edit profil');
      await name(tester, '  Nama Baru  ');
      await tapText(tester, 'Pohon');
      final dropdown = find.byType(DropdownButtonFormField<int>);
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Belum memilih').last);
      await tester.pumpAndSettle();
      await tapText(tester, 'Energi');
      await tapText(tester, 'Sampah');
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tapText(tester, 'Simpan profil');
      expect(saves, 1);
      expect(find.text('Nama Baru'), findsOneWidget);
      expect(find.bySemanticsLabel('Avatar Pohon'), findsOneWidget);
      expect(find.text('Area fokus: Sampah'), findsOneWidget);
      expect(find.text('Profil berhasil disimpan.'), findsOneWidget);
      expect(session.token, 'profile-token');
      await tester.tap(find.byTooltip('Muat ulang profil'));
      await tester.pumpAndSettle();
      expect(find.text('Nama Baru'), findsOneWidget);
      expect(find.text('@pemilik'), findsOneWidget);
    },
  );

  testWidgets(
    'Nama kosong tidak dikirim dan batal edit mempertahankan profil',
    (tester) async {
      var saves = 0;
      await mount(tester, (request) async {
        if (request.url.path.endsWith('/modes/')) {
          return jsonResponse(transportModes);
        }
        if (request.method == 'PATCH') saves++;
        return jsonResponse(profile);
      });
      await tapText(tester, 'Edit profil');
      await name(tester, '   ');
      await tapText(tester, 'Simpan profil');
      expect(saves, 0);
      expect(find.text('Nama tampilan wajib diisi.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Nama Awal'), findsOneWidget);
    },
  );

  for (final status in [400, 401, 404, 500]) {
    testWidgets('Simpan profil HTTP $status menjaga alur sesi dan input', (
      tester,
    ) async {
      final session = await mount(tester, (request) async {
        if (request.url.path.endsWith('/modes/')) {
          return jsonResponse(transportModes);
        }
        if (request.method == 'PATCH') {
          return jsonResponse({
            'display_name': ['Nama ditolak.'],
          }, status);
        }
        return jsonResponse(profile);
      });
      await tapText(tester, 'Edit profil');
      await name(tester, 'Nama Belum Tersimpan');
      await tapText(tester, 'Simpan profil');
      if (status == 401) {
        expect(session.isLoggedIn, false);
        expect(find.text('Masuk'), findsOneWidget);
        expect(find.text('Atur profilmu'), findsNothing);
      } else {
        expect(session.isLoggedIn, true);
        expect(find.text('Atur profilmu'), findsOneWidget);
        final controller = tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Nama tampilan'),
            )
            .controller!;
        expect(controller.text, 'Nama Belum Tersimpan');
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
      }
    });
  }

  testWidgets(
    'Hapus meminta password dan konfirmasi; password salah tidak menghapus sesi',
    (tester) async {
      var attempts = 0;
      final session = await mount(tester, (request) async {
        if (request.url.path.endsWith('/delete/')) {
          attempts++;
          expect(jsonDecode(request.body), {
            'password': ' password ',
            'confirm': true,
          });
          return attempts == 1
              ? jsonResponse({
                  'password': ['Password tidak sesuai.'],
                }, 400)
              : http.Response('', 204);
        }
        return jsonResponse(profile);
      });
      await tapText(tester, 'Hapus akun');
      await tapText(tester, 'Hapus akun saya permanen');
      expect(attempts, 0);
      final password = find.widgetWithText(
        TextFormField,
        'Kata sandi saat ini',
      );
      await tester.ensureVisible(password);
      await tester.enterText(password, ' password ');
      await tapText(tester, 'Hapus akun saya permanen');
      expect(attempts, 0);
      expect(
        find.text('Centang persetujuan penghapusan akun.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tapText(tester, 'Hapus akun saya permanen');
      expect(attempts, 1);
      expect(session.isLoggedIn, true);
      expect(find.textContaining('Password tidak sesuai.'), findsOneWidget);
      await tapText(tester, 'Hapus akun saya permanen');
      expect(attempts, 2);
      expect(session.isLoggedIn, false);
      expect(find.text('Masuk'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).containsKey('auth_token'),
        false,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hapus akun permanen?'), findsNothing);
    },
  );

  testWidgets('Batal hapus tidak mengirim request penghapusan', (tester) async {
    var deletions = 0;
    await mount(tester, (request) async {
      if (request.url.path.endsWith('/delete/')) deletions++;
      return jsonResponse(profile);
    });
    await tapText(tester, 'Hapus akun');
    await tapText(tester, 'Batal, kembali ke profil');
    expect(deletions, 0);
    expect(find.text('Nama Awal'), findsOneWidget);
  });

  testWidgets(
    'Edit profil tetap bisa di-scroll pada ponsel kecil dengan keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await mount(
        tester,
        (request) async => request.url.path.endsWith('/modes/')
            ? jsonResponse(transportModes)
            : jsonResponse(profile),
      );
      await tapText(tester, 'Edit profil');
      await name(tester, 'Nama Mobile');
      await tester.ensureVisible(find.text('Simpan profil'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
