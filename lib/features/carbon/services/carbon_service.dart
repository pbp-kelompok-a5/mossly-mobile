import 'package:latlong2/latlong.dart';

import '../../../core/api_client.dart';
import '../models/carbon_history.dart';
import '../models/carbon_journey.dart';

/// Semua request memakai klien bersama, termasuk header token dari Session.
class CarbonService {
  const CarbonService(this.api);

  final ApiClient api;

  Future<List<CarbonMode>> getModes() async => (await getModeOptions()).modes;

  Future<({List<CarbonMode> modes, String? preferred})> getModeOptions() async {
    final response = carbonObject(await api.get('/carbon/modes/'));
    final modes = response['modes'];
    if (modes is! List) {
      throw const FormatException('Daftar transportasi tidak valid.');
    }
    return (
      modes: List<CarbonMode>.unmodifiable(
        modes.map((item) => CarbonMode.fromJson(carbonObject(item))),
      ),
      preferred: response['preferred_mode'] as String?,
    );
  }

  Future<CarbonHistory> getHistory({String mode = '', int page = 1}) async {
    final response = await api.get(
      '/carbon/trips/',
      query: {
        if (mode.isNotEmpty) 'mode': mode,
        'sort': 'newest',
        'page': page,
      },
    );
    return CarbonHistory.fromJson(carbonObject(response));
  }

  Future<List<CarbonLocation>> searchLocations(String query) async {
    final response = carbonObject(
      await api.get('/carbon/geocode/', query: {'q': query}),
    );
    final results = response['results'];
    if (results is! List) {
      throw const FormatException('Hasil pencarian lokasi tidak valid.');
    }
    return results
        .map((item) => CarbonLocation.fromSearch(carbonObject(item)))
        .toList();
  }

  Future<CarbonLocation> locationAt(LatLng point) async =>
      CarbonLocation.fromSearch(
        carbonObject(
          await api.get(
            '/carbon/reverse/',
            query: {'lat': point.latitude, 'lon': point.longitude},
          ),
        ),
      );

  Future<CarbonEstimate> estimate({
    required CarbonLocation origin,
    required CarbonLocation destination,
    required String mode,
    required DateTime date,
  }) async => CarbonEstimate.fromJson(
    carbonObject(
      await api.get(
        '/carbon/route/',
        query: {
          'olat': origin.point.latitude,
          'olon': origin.point.longitude,
          'dlat': destination.point.latitude,
          'dlon': destination.point.longitude,
          'mode': mode,
          'date': date.toIso8601String().split('T').first,
        },
      ),
    ),
  );

  Future<CarbonJourney> getTrip(int id) async =>
      CarbonJourney.fromJson(carbonObject(await api.get('/carbon/trips/$id/')));

  Future<CarbonJourney> saveTrip({
    int? id,
    required CarbonLocation origin,
    required CarbonLocation destination,
    required String mode,
    required DateTime date,
    required String note,
  }) async {
    final body = {
      ...origin.fields('origin'),
      ...destination.fields('destination'),
      'mode': mode,
      'trip_date': date.toIso8601String().split('T').first,
      'note': note,
    };
    final response = id == null
        ? await api.post('/carbon/trips/', body: body)
        : await api.patch('/carbon/trips/$id/', body: body);
    return CarbonJourney.fromJson(carbonObject(response));
  }

  Future<void> deleteTrip(int id) async {
    await api.delete('/carbon/trips/$id/');
  }
}

String carbonRequestError(Object error) {
  if (error is ApiException) {
    if (error.statusCode == 401) return 'Sesi berakhir. Silakan login kembali.';
    final body = error.body;
    if (body is Map) {
      for (final value in body.values) {
        if (value is List && value.isNotEmpty && value.first is String) {
          return value.first as String;
        }
      }
      final detail = body['detail'] ?? body['error'];
      if (detail is String) return detail;
    }
    if (error.statusCode == 404 && body == null) {
      return 'Layanan Carbon belum tersedia di server. Silakan hubungi pengelola.';
    }
    if (error.statusCode == 405) {
      return 'Layanan Carbon di server belum mendukung tindakan ini.';
    }
    return error.message;
  }
  if (error is FormatException) return error.message;
  return 'Periksa koneksi atau layanan lokasi, lalu coba lagi.';
}
