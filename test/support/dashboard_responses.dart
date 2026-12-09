import 'dart:convert';

import 'package:http/http.dart' as http;

http.Response? dashboardResponse(http.Request request) {
  if (request.method != 'GET') return null;

  final data = switch (request.url.path) {
    '/api/v1/dashboard/summary/' => {
      'month': '2026-12',
      'emission_kg': 0,
      'target_kg': null,
      'streak': {'now': 0, 'best': 0},
      'goals': {'done': 0, 'total': 0},
      'community_actions': 0,
      'badges': {'earned': 0, 'total': 0},
    },
    '/api/v1/dashboard/badges/' => {'earned': 0, 'total': 0, 'badges': []},
    _ => null,
  };

  return data == null
      ? null
      : http.Response(
          jsonEncode(data),
          200,
          headers: {'content-type': 'application/json'},
        );
}
