import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/carbon_history.dart';
import 'carbon_format.dart';

const carbonAssets = 'lib/features/carbon/assets';
const carbonGutter = MosslySpace.s4 + MosslySpace.s1;

TextStyle carbonText(double size, {Color? color, FontWeight? weight}) =>
    TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: size,
      height: 1.5,
      color: color ?? MosslyColors.moss800,
      fontWeight: weight,
    );

ThemeData carbonTheme(BuildContext context) {
  final base = Theme.of(context);
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'PlusJakartaSans'),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: MosslyColors.neutral0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        fontFamily: 'RedHatDisplay',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: MosslyColors.moss800,
      ),
    ),
  );
}

class CarbonBrand extends StatelessWidget {
  const CarbonBrand({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(
        'assets/branding/mossly-mark.png',
        width: 36,
        height: 36,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: MosslySpace.s2),
      const Text(
        'mossly',
        style: TextStyle(
          fontFamily: 'RedHatDisplay',
          fontSize: 25,
          fontWeight: FontWeight.w700,
          color: MosslyColors.moss800,
        ),
      ),
    ],
  );
}

BoxDecoration carbonCardDecoration() => BoxDecoration(
  color: MosslyColors.neutral0,
  borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
  border: Border.all(color: MosslyColors.sand200),
  boxShadow: [
    BoxShadow(
      color: MosslyColors.moss900.withValues(alpha: 0.07),
      blurRadius: MosslySpace.s1,
      offset: const Offset(0, 2),
    ),
  ],
);

class CarbonHero extends StatelessWidget {
  const CarbonHero({super.key, required this.onRecord});
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 580;
      return ClipRRect(
        borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
        child: ColoredBox(
          color: MosslyColors.moss500,
          child: Stack(
            children: [
              if (wide)
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 210,
                  child: _illustration(),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 18, wide ? 225 : 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CARBON FOOTPRINT TRACKER',
                      style: carbonText(
                        11,
                        color: MosslyColors.sand300,
                        weight: FontWeight.w700,
                      ).copyWith(letterSpacing: 1),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Setiap perjalanan punya jejak.',
                      style: TextStyle(
                        fontFamily: 'RedHatDisplay',
                        fontSize: wide ? 32 : 27,
                        height: 1.12,
                        fontWeight: FontWeight.w700,
                        color: MosslyColors.sand50,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Catat perjalananmu dan kenali estimasi emisi transportasi sehari-hari.',
                      style: carbonText(14, color: MosslyColors.sand50),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: MosslySpace.s3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: onRecord,
                          style: FilledButton.styleFrom(
                            backgroundColor: MosslyColors.sand50,
                            foregroundColor: MosslyColors.moss800,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Catat perjalanan'),
                        ),
                        if (!wide)
                          SizedBox(
                            width: 112,
                            height: 66,
                            child: _illustration(),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _illustration() => Image.asset(
    '$carbonAssets/hero-mobile.png',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

class CarbonSummaryCard extends StatelessWidget {
  const CarbonSummaryCard({super.key, required this.summary});
  final CarbonSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    decoration: carbonCardDecoration(),
    padding: const EdgeInsets.all(carbonGutter),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stat(
            'Jumlah',
            carbonNumber(summary.totalTrips, decimals: 0),
            'perjalanan',
            'stat-route-mobile',
          ),
          _divider(),
          _stat(
            'Total jarak',
            carbonNumber(summary.totalDistanceKm),
            'km',
            'stat-pin-mobile',
          ),
          _divider(),
          _stat(
            'Estimasi emisi',
            carbonEmission(summary.totalEmissionKg),
            'kg CO₂e',
            'stat-leaf-mobile',
          ),
        ],
      ),
    ),
  );

  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: MosslySpace.s3),
    child: VerticalDivider(width: 1, thickness: 1, color: MosslyColors.sand200),
  );

  Widget _stat(String title, String value, String unit, String icon) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: icon == 'stat-leaf-mobile'
                      ? MosslyColors.clay100
                      : MosslyColors.moss100,
                  borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
                ),
                child: Image.asset(
                  '$carbonAssets/$icon.png',
                  width: 18,
                  height: 18,
                ),
              ),
            ),
            const SizedBox(height: MosslySpace.s1),
            Text(title, style: carbonText(11, weight: FontWeight.w600)),
            const SizedBox(height: MosslySpace.s1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: carbonText(28, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: MosslySpace.s1),
            Text(unit, style: carbonText(12, color: MosslyColors.neutral600)),
          ],
        ),
      );
}

class CarbonTripCard extends StatelessWidget {
  const CarbonTripCard({
    super.key,
    required this.trip,
    this.onView,
    this.onEdit,
    this.onDelete,
  });
  final CarbonTrip trip;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Container(
    decoration: carbonCardDecoration(),
    padding: const EdgeInsets.all(carbonGutter),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: MosslyColors.moss50,
                borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
              ),
              padding: const EdgeInsets.all(MosslySpace.s3),
              child: _modeIcon(),
            ),
            const SizedBox(width: MosslySpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.modeName,
                    style: carbonText(20, weight: FontWeight.w600),
                  ),
                  Text(
                    carbonDate(trip.date),
                    style: carbonText(13, color: MosslyColors.neutral600),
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
        const SizedBox(height: MosslySpace.s4),
        _location(trip.origin, MosslyColors.moss500, first: true),
        _location(trip.destination, MosslyColors.clay500),
        if (trip.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: MosslySpace.s3),
            child: Container(
              padding: const EdgeInsets.only(left: MosslySpace.s3),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: MosslyColors.sand300, width: 3),
                ),
              ),
              child: Text(
                trip.note,
                style: carbonText(13, color: MosslyColors.neutral600),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: MosslySpace.s4),
          child: Divider(height: 1, color: MosslyColors.sand200),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _metric('Jarak', carbonNumber(trip.distanceKm), 'km'),
            ),
            const SizedBox(width: MosslySpace.s3),
            Expanded(
              child: _metric(
                'Estimasi emisi',
                carbonEmission(trip.emissionKg),
                'kg CO₂e',
              ),
            ),
          ],
        ),
        if (onView != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onView,
              child: const Text('Lihat detail'),
            ),
          ),
        if (trip.emissionKg == 0)
          Padding(
            padding: const EdgeInsets.only(top: MosslySpace.s3),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: MosslySpace.s3,
                vertical: MosslySpace.s2,
              ),
              decoration: BoxDecoration(
                color: MosslyColors.moss100,
                borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.eco_outlined,
                    size: 16,
                    color: MosslyColors.moss500,
                  ),
                  const SizedBox(width: MosslySpace.s2),
                  Flexible(
                    child: Text(
                      'Nol emisi langsung',
                      style: carbonText(
                        11,
                        color: MosslyColors.moss500,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget _modeIcon() {
    const icons = {
      'mobil': 'history-mobil-mobile',
      'motor': 'history-motor-mobile',
      'sepeda': 'history-sepeda-mobile',
      'jalan': 'jalan',
    };
    final icon = icons[trip.modeCode];
    return ExcludeSemantics(
      child: icon == null
          ? const Icon(
              Icons.route_outlined,
              color: MosslyColors.moss500,
              size: 24,
            )
          : Image.asset('$carbonAssets/$icon.png', width: 24, height: 24),
    );
  }

  Widget _location(String label, Color color, {bool first = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 12,
        child: Column(
          children: [
            const SizedBox(height: MosslySpace.s2),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            if (first)
              Container(
                width: 2,
                height: MosslySpace.s4,
                color: MosslyColors.sand300,
              ),
          ],
        ),
      ),
      const SizedBox(width: MosslySpace.s3),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: MosslySpace.s2),
          child: Text(label, style: carbonText(14)),
        ),
      ),
    ],
  );

  Widget _metric(String title, String value, String unit) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: carbonText(12, color: MosslyColors.neutral600)),
      const SizedBox(height: MosslySpace.s1),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: MosslySpace.s1,
        children: [
          Text(value, style: carbonText(26, weight: FontWeight.w600)),
          Text(unit, style: carbonText(12, color: MosslyColors.neutral600)),
        ],
      ),
    ],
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
