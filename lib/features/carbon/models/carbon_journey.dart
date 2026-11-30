import 'package:latlong2/latlong.dart';

import 'carbon_history.dart';

class CarbonLocation {
  const CarbonLocation(this.name, this.point, {this.token});

  final String name;
  final LatLng point;
  final String? token;

  factory CarbonLocation.fromSearch(Map<String, dynamic> json) {
    final name = json['name'];
    final token = json['location_token'];
    if (name is! String || name.isEmpty || token is! String || token.isEmpty) {
      throw const FormatException('Pilihan lokasi tidak valid.');
    }
    return CarbonLocation(name, _point(json['lat'], json['lon']), token: token);
  }

  Map<String, Object> fields(String prefix) => {
    '${prefix}_label': name,
    '${prefix}_lat': point.latitude,
    '${prefix}_lng': point.longitude,
    '${prefix}_token': ?token,
  };
}

class CarbonEstimate {
  const CarbonEstimate({
    required this.distanceKm,
    required this.emissionKg,
    required this.durationMinutes,
    required this.lines,
  });

  final double distanceKm;
  final double emissionKg;
  final double? durationMinutes;
  final List<List<LatLng>> lines;

  factory CarbonEstimate.fromJson(Map<String, dynamic> json) => CarbonEstimate(
    distanceKm: _number(json['distance_km']),
    emissionKg: _number(json['co2e_kg']),
    durationMinutes: _minutes(json['duration_minutes']),
    lines: _lines(json['route_geometry']),
  );
}

class CarbonJourney {
  const CarbonJourney(this.trip, this.origin, this.destination, this.estimate);

  final CarbonTrip trip;
  final CarbonLocation origin;
  final CarbonLocation destination;
  final CarbonEstimate estimate;

  factory CarbonJourney.fromJson(Map<String, dynamic> json) {
    final trip = CarbonTrip.fromJson(json);
    final duration = _minutes(json['duration_s']);
    return CarbonJourney(
      trip,
      CarbonLocation(
        trip.origin,
        _point(json['origin_lat'], json['origin_lng']),
      ),
      CarbonLocation(
        trip.destination,
        _point(json['destination_lat'], json['destination_lng']),
      ),
      CarbonEstimate(
        distanceKm: trip.distanceKm,
        emissionKg: trip.emissionKg,
        durationMinutes: duration == null ? null : duration / 60,
        lines: _lines(json['route_geometry']),
      ),
    );
  }
}

double _number(Object? value) {
  final result = value is num ? value.toDouble() : double.tryParse('$value');
  if (result == null || !result.isFinite) {
    throw const FormatException('Angka perjalanan tidak valid.');
  }
  return result;
}

double? _minutes(Object? value) => value == null ? null : _number(value);

LatLng _point(Object? lat, Object? lon) {
  final latitude = _number(lat);
  final longitude = _number(lon);
  if (latitude.abs() > 90 || longitude.abs() > 180) {
    throw const FormatException('Koordinat lokasi tidak valid.');
  }
  return LatLng(latitude, longitude);
}

List<List<LatLng>> _lines(Object? geometry) {
  if (geometry is! Map || geometry['coordinates'] is! List) return const [];
  final coordinates = geometry['coordinates'] as List;
  final lines = switch (geometry['type']) {
    'LineString' => [coordinates],
    'MultiLineString' => coordinates,
    _ => const [],
  };
  return [
    for (final line in lines)
      if (line is List)
        [
          for (final pair in line)
            if (pair is List && pair.length >= 2) _point(pair[1], pair[0]),
        ],
  ];
}
