import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mossly_mobile/app.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/dashboard_responses.dart';

void main() {
  testWidgets('lima tab modul tampil dan bisa berpindah', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final session = Session();
    await session.signIn('test-token');
    var dashboardRequests = 0;
    final client = MockClient((request) async {
      final dashboard = dashboardResponse(request);
      if (dashboard != null) {
        dashboardRequests++;
        return dashboard;
      }
      if (request.url.path.endsWith('/community/threads/')) {
        return http.Response(
          '{"category":"","results":[],"pagination":{"page":1,"total_pages":1,"has_next":false,"has_previous":false}}',
          200,
        );
      }
      if (!request.url.path.endsWith('/auth/me/')) {
        return http.Response('{"detail":"Not used in navigation test"}', 404);
      }
      return http.Response(
        '{"id":1,"username":"sheva","email":"sheva@example.test","display_name":"Sheva","umur":18,"is_onboarded":true}',
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MosslyApp(
        session: session,
        apiClient: ApiClient(session, httpClient: client),
      ),
    );

    await tester.pumpAndSettle();

    // cek jumlah 5 widget
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Selamat datang di kebunmu!'), findsOneWidget);
    expect(dashboardRequests, 2);

    // klik ikon community
    await tester.tap(find.byIcon(Icons.forum_outlined));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Sustainability Community'), findsOneWidget);
    expect(
      find.byTooltip('Muat ulang komunitas').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Cerita belum bisa dimuat'), findsNothing);

    await tester.tap(find.byIcon(Icons.dashboard_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang di kebunmu!'), findsOneWidget);
    expect(dashboardRequests, 4);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Sheva'), findsOneWidget);
  });
}
