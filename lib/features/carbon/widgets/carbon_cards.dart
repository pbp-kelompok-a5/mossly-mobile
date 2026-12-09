import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme.dart';
import '../models/carbon_history.dart';
import 'carbon_format.dart';

const carbonAssets = 'lib/features/carbon/assets';
const carbonGutter = 24.0;

TextStyle carbonText(double size, {Color? color, FontWeight? weight}) =>
    TextStyle(
      fontFamily: size >= 20 ? 'RedHatDisplay' : 'PlusJakartaSans',
      fontSize: size,
      height: 1.4,
      color: color ?? MosslyColors.moss800,
      fontWeight: weight,
    );

ThemeData carbonTheme(BuildContext context) {
  final base = Theme.of(context);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
    borderSide: const BorderSide(color: MosslyColors.sand300),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'PlusJakartaSans'),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MosslyColors.neutral0,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: MosslyColors.moss500, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        textStyle: carbonText(16, weight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        backgroundColor: MosslyColors.neutral0,
        side: const BorderSide(color: MosslyColors.sand300),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: MosslyColors.neutral0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: carbonText(24, weight: FontWeight.w700),
    ),
  );
}

class CarbonBrand extends StatelessWidget {
  const CarbonBrand({super.key});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/branding/mossly-logo.svg',
    width: 143,
    height: 38,
    semanticsLabel: 'Mossly',
  );
}

BoxDecoration carbonCardDecoration() => BoxDecoration(
  color: MosslyColors.neutral0,
  borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
);

class CarbonSummaryCard extends StatelessWidget {
  const CarbonSummaryCard({super.key, required this.summary});
  final CarbonSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    decoration: carbonCardDecoration(),
    padding: const EdgeInsets.all(16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stat(
          'Jumlah',
          carbonNumber(summary.totalTrips, decimals: 0),
          'perjalanan',
        ),
        const SizedBox(width: 8),
        _stat('Total jarak', carbonNumber(summary.totalDistanceKm), 'km'),
        const SizedBox(width: 8),
        _stat(
          'Estimasi emisi',
          carbonEmission(summary.totalEmissionKg),
          'kg CO₂e',
        ),
      ],
    ),
  );

  Widget _stat(String title, String value, String unit) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: carbonText(11, color: MosslyColors.neutral600)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: carbonText(24, weight: FontWeight.w700)),
        ),
        const SizedBox(height: 4),
        Text(unit, style: carbonText(11, color: MosslyColors.neutral600)),
      ],
    ),
  );
}

class CarbonTripCard extends StatelessWidget {
  const CarbonTripCard({
    super.key,
    required this.trip,
    this.onEdit,
    this.onDelete,
  });
  final CarbonTrip trip;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Container(
    decoration: carbonCardDecoration(),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trip.modeName, style: carbonText(18)),
                  Text(
                    carbonDate(trip.date),
                    style: carbonText(12, color: MosslyColors.neutral600),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit perjalanan',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Hapus perjalanan',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _location(trip.origin),
        const SizedBox(height: 12),
        _location(trip.destination),
        if (trip.note.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            trip.note,
            style: carbonText(12, color: MosslyColors.neutral600),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _metric('Jarak', carbonNumber(trip.distanceKm), 'km'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metric(
                'Estimasi emisi',
                carbonEmission(trip.emissionKg),
                'kg CO₂e',
              ),
            ),
          ],
        ),
        if (trip.durationSeconds case final seconds?) ...[
          const SizedBox(height: 8),
          Text(
            'Estimasi waktu: ${carbonNumber(seconds / 60)} menit',
            style: carbonText(12, color: MosslyColors.neutral600),
          ),
        ],
        if (trip.emissionKg == 0) ...[
          const SizedBox(height: 12),
          Text(
            'Nol emisi langsung',
            style: carbonText(11, color: MosslyColors.moss500),
          ),
        ],
      ],
    ),
  );

  Widget _location(String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Icons.location_on_outlined, size: 18),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          label,
          style: carbonText(13, color: MosslyColors.neutral600),
        ),
      ),
    ],
  );

  Widget _metric(String label, String value, String unit) => Semantics(
    label: '$label: $value $unit',
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        '$value $unit',
        style: carbonText(20, weight: FontWeight.w700),
      ),
    ),
  );
}

class CarbonEmptyState extends StatelessWidget {
  const CarbonEmptyState({
    super.key,
    required this.filtered,
    required this.onClearFilter,
  });
  final bool filtered;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) => Container(
    decoration: carbonCardDecoration(),
    padding: const EdgeInsets.all(MosslySpace.s6),
    child: Column(
      children: [
        ExcludeSemantics(
          child: Image.asset(
            '$carbonAssets/empty-trip.png',
            width: 160,
            height: 120,
          ),
        ),
        const SizedBox(height: MosslySpace.s4),
        Text(
          filtered
              ? 'Tidak ada perjalanan untuk moda ini'
              : 'Belum ada perjalanan',
          textAlign: TextAlign.center,
          style: carbonText(20, weight: FontWeight.w600),
        ),
        const SizedBox(height: MosslySpace.s2),
        Text(
          filtered
              ? 'Pilih moda lain atau lihat semua perjalananmu.'
              : 'Perjalanan yang kamu catat di Mossly akan tampil di sini.',
          textAlign: TextAlign.center,
          style: carbonText(14, color: MosslyColors.neutral600),
        ),
        if (filtered)
          Padding(
            padding: const EdgeInsets.only(top: MosslySpace.s4),
            child: OutlinedButton(
              onPressed: onClearFilter,
              child: const Text('Lihat semua perjalanan'),
            ),
          ),
      ],
    ),
  );
}
