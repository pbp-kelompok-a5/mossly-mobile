import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:mossly_mobile/core/theme.dart';
import 'package:mossly_mobile/features/carbon/models/carbon_history.dart';
import 'package:mossly_mobile/features/carbon/pages/carbon_trip_form.dart';
import 'package:mossly_mobile/features/carbon/services/carbon_service.dart';
import 'package:mossly_mobile/features/carbon/widgets/carbon_location_search.dart';
import 'package:mossly_mobile/features/carbon/widgets/carbon_trip_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response reply(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<CarbonService> service(
    Future<http.Response> Function(http.Request) handler,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final session = Session();
    await session.signIn('test-token');
    final client = MockClient(handler);
    addTearDown(client.close);
    return CarbonService(ApiClient(session, httpClient: client));
  }

  test('missing endpoint differs from a location or route not found', () {
    expect(
      carbonRequestError(ApiException(404, 'Permintaan gagal (404).')),
      contains('belum tersedia di server'),
    );
    expect(
      carbonRequestError(
        ApiException(404, 'Not found', {
          'error': 'Alamat titik ini tidak ditemukan. Pilih titik lain.',
          'code': 'location_not_found',
        }),
      ),
      'Alamat titik ini tidak ditemukan. Pilih titik lain.',
    );
  });

  testWidgets('failed search retries the same query without retyping', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = await service((request) async {
      requests.add(request);
      if (requests.length == 1) return http.Response('Not Found', 404);
      return reply({
        'results': [
          {
            'name': 'Universitas Indonesia',
            'lat': -6.36,
            'lon': 106.83,
            'location_token': 'origin-token',
          },
        ],
      });
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildMosslyTheme(),
        home: Scaffold(
          body: CarbonLocationSearch(service: api, title: 'Cari lokasi asal'),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Universitas Indonesia');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('belum tersedia di server'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(ListTile, 'Universitas Indonesia'),
      findsOneWidget,
    );
    expect(requests, hasLength(2));
    expect(requests.first.url, requests.last.url);
    expect(requests.last.headers['Authorization'], 'Token test-token');
    expect(tester.takeException(), isNull);
  });

  testWidgets('map selection reports failure beside the map and retries', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cache = Directory.systemTemp.createTempSync('mossly-map-retry-');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => cache.path);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      cache.deleteSync(recursive: true);
    });

    final requests = <http.Request>[];
    final pending = Completer<http.Response>();
    final api = await service((request) async {
      expect(request.url.path, '/api/v1/carbon/reverse/');
      requests.add(request);
      if (requests.length == 1) return pending.future;
      return reply({
        'name': 'Titik asal terpilih',
        'lat': double.parse(request.url.queryParameters['lat']!),
        'lon': double.parse(request.url.queryParameters['lon']!),
        'location_token': 'map-origin-token',
      });
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildMosslyTheme(),
        home: CarbonTripForm(
          service: api,
          modes: const [CarbonMode(code: 'mobil', name: 'Mobil')],
          preferredMode: 'mobil',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih asal di peta'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(CarbonTripMap)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mencari alamat titik yang dipilih…'), findsOneWidget);
    expect(requests, hasLength(1));
    pending.complete(reply({'error': 'Layanan sedang sibuk.'}, 503));
    await tester.pumpAndSettle();
    expect(find.text('Layanan sedang sibuk.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Layanan sedang sibuk.')).dy,
      lessThan(tester.getTopLeft(find.byType(CarbonTripMap)).dy),
    );
    expect(
      tester.widget<CarbonTripMap>(find.byType(CarbonTripMap)).origin,
      isNull,
    );
    await tester.tap(find.text('Coba lagi titik ini'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
    expect(requests.first.url, requests.last.url);
    expect(requests.last.headers['Authorization'], 'Token test-token');
    expect(
      tester.widget<CarbonTripMap>(find.byType(CarbonTripMap)).origin?.name,
      'Titik asal terpilih',
    );
    expect(find.text('Layanan sedang sibuk.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
