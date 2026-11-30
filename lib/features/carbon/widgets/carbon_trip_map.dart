import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme.dart';
import '../models/carbon_journey.dart';

class CarbonTripMap extends StatefulWidget {
  const CarbonTripMap({
    super.key,
    this.origin,
    this.destination,
    this.estimate,
    this.onPick,
  });

  final CarbonLocation? origin;
  final CarbonLocation? destination;
  final CarbonEstimate? estimate;
  final ValueChanged<LatLng>? onPick;

  @override
  State<CarbonTripMap> createState() => _CarbonTripMapState();
}

class _CarbonTripMapState extends State<CarbonTripMap> {
  final _controller = MapController();

  @override
  void didUpdateWidget(CarbonTripMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.origin != oldWidget.origin ||
        widget.destination != oldWidget.destination ||
        widget.estimate != oldWidget.estimate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fit();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fit() {
    final points = [
      if (widget.origin case final location?) location.point,
      if (widget.destination case final location?) location.point,
      for (final line in widget.estimate?.lines ?? const <List<LatLng>>[])
        ...line,
    ];
    if (points.isEmpty) return;
    if (points.length == 1) {
      _controller.move(points.first, 14);
      return;
    }
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.all(34),
        maxZoom: 16,
      ),
    );
  }

  void _zoom(double delta) {
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + delta).clamp(3.0, 19.0));
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
    child: SizedBox(
      height: 250,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: const LatLng(-6.365, 106.828),
              initialZoom: 13,
              minZoom: 3,
              maxZoom: 19,
              onMapReady: _fit,
              onTap: (_, point) => widget.onPick?.call(point),
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.all &
                    ~InteractiveFlag.rotate &
                    ~InteractiveFlag.scrollWheelZoom,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mossly_mobile',
                maxNativeZoom: 19,
              ),
              PolylineLayer(
                polylines: [
                  for (final line
                      in widget.estimate?.lines ?? const <List<LatLng>>[])
                    if (line.length > 1)
                      Polyline(
                        points: line,
                        color: MosslyColors.moss500,
                        strokeWidth: 5,
                      ),
                ],
              ),
              MarkerLayer(
                markers: [
                  if (widget.origin case final location?)
                    _marker(location, 'Asal', MosslyColors.moss500),
                  if (widget.destination case final location?)
                    _marker(location, 'Tujuan', MosslyColors.clay500),
                ],
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Material(
                color: MosslyColors.sand50,
                child: InkWell(
                  onTap: () => launchUrl(
                    Uri.https('www.openstreetmap.org', '/copyright'),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(
                        fontSize: 10,
                        color: MosslyColors.moss800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: Material(
              color: MosslyColors.neutral0,
              borderRadius: BorderRadius.circular(10),
              child: Column(
                children: [
                  IconButton(
                    tooltip: 'Perbesar peta',
                    onPressed: () => _zoom(1),
                    icon: const Icon(Icons.add),
                  ),
                  IconButton(
                    tooltip: 'Perkecil peta',
                    onPressed: () => _zoom(-1),
                    icon: const Icon(Icons.remove),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Marker _marker(CarbonLocation location, String label, Color color) => Marker(
    point: location.point,
    alignment: Alignment.topCenter,
    child: Tooltip(
      message: '$label: ${location.name}',
      child: Icon(Icons.location_on, color: color, size: 36),
    ),
  );
}
