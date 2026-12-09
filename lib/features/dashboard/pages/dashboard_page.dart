import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../carbon/widgets/carbon_cards.dart';
import '../../habits/widgets/async_states.dart';
import '../models/dashboard_data.dart';
import '../services/dashboard_service.dart';

const _clay = Color(0xFFD98B4F);
const _pink = Color(0xFFE88AA6);
const _mossDark = Color(0xFF4A6B38);
const _mossLight = Color(0xFF5B7D44);

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardData {
  const _DashboardData(this.summary, this.badges);

  final DashboardSummary summary;
  final BadgeOverview badges;
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<_DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData> _load() async {
    final service = DashboardService.of(context);
    final results = await Future.wait<Object>([
      service.fetchSummary(),
      service.fetchBadges(),
    ]);
    return _DashboardData(
      results[0] as DashboardSummary,
      results[1] as BadgeOverview,
    );
  }

  void _retry() {
    setState(() => _future = _load());
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        textTheme: base.textTheme.apply(fontFamily: 'PlusJakartaSans'),
      ),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _DashboardHeader(onRefresh: _retry),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: FutureBuilder<_DashboardData>(
                    future: _future,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return _DashboardContent(
                          data: snapshot.data!,
                          name: _userName(context),
                        );
                      }
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const LoadingState();
                      }
                      final error = snapshot.error;
                      return ErrorState(
                        message: error is DashboardServiceException
                            ? error.message
                            : 'Terjadi kesalahan yang tidak terduga.',
                        onRetry: _retry,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        carbonGutter,
        MosslySpace.s2,
        MosslySpace.s2,
        0,
      ),
      child: Row(
        children: [
          const CarbonBrand(),
          const Spacer(),
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, color: MosslyColors.moss800),
          ),
        ],
      ),
    );
  }
}

String? _userName(BuildContext context) => null;

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data, this.name});

  final _DashboardData data;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final summary = data.summary;
    final scheme = Theme.of(context).colorScheme;
    final isEmpty = summary.emissionKg == 0 &&
        summary.streakBest == 0 &&
        summary.goalsTotal == 0 &&
        summary.communityActions == 0 &&
        summary.badgesEarned == 0;
    final target = summary.targetKg;
    final hasTarget = target != null && target > 0;
    final over = hasTarget && summary.emissionKg > target;
    final emissionNote = summary.emissionKg == 0
        ? 'belum ada perjalanan'
        : hasTarget
            ? (over
                ? 'Melebihi target ${target.toStringAsFixed(1)} kg'
                : 'Target ${target.toStringAsFixed(1)} kg')
            : 'Target belum diatur';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(MosslySpace.s4),
      children: [
        _Hero(summary: summary, isEmpty: isEmpty, name: name),
        const SizedBox(height: MosslySpace.s4),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.eco_outlined,
                  color: _clay,
                  label: 'Total emisi bulan ini',
                  value: '${summary.emissionKg.toStringAsFixed(1)} kg CO₂e',
                  note: emissionNote,
                  noteColor: over ? scheme.error : null,
                ),
              ),
              const SizedBox(width: MosslySpace.s4),
              Expanded(
                child: _StatCard(
                  icon: Icons.local_fire_department_outlined,
                  color: scheme.primary,
                  label: 'Streak aktif',
                  value: '${summary.streakNow} hari',
                  note: summary.streakNow == 0
                      ? 'mulai dari habit pertama'
                      : 'Terbaik ${summary.streakBest} hari',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: MosslySpace.s4),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.track_changes,
                  color: _pink,
                  label: 'Goal selesai',
                  value: '${summary.goalsDone} / ${summary.goalsTotal}',
                  note: summary.goalsTotal == 0
                      ? 'belum ada goal'
                      : 'goal selesai',
                ),
              ),
              const SizedBox(width: MosslySpace.s4),
              Expanded(
                child: _StatCard(
                  icon: Icons.chat_bubble_outline,
                  color: _clay,
                  label: 'Aksi komunitas',
                  value: '${summary.communityActions} aksi',
                  note: summary.communityActions == 0
                      ? 'belum ada thread'
                      : 'aksi komunitas',
                ),
              ),
            ],
          ),
        ),
        if (isEmpty) ...[
          const SizedBox(height: MosslySpace.s4),
          const _StartCard(),
        ],
        const SizedBox(height: MosslySpace.s4),
        _BadgeCollection(overview: data.badges),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.summary, required this.isEmpty, this.name});

  final DashboardSummary summary;
  final bool isEmpty;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onPrimary.withAlpha(217);
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_mossDark, _mossLight],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _HeroScenery())),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 240),
            child: Padding(
              padding: const EdgeInsets.all(MosslySpace.s6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PERSONAL SUSTAINABILITY DASHBOARD',
                    style: text.labelSmall?.copyWith(
                      color: muted,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: MosslySpace.s2),
                  Text(
                    'Selamat datang di kebunmu!',
                    style: text.displaySmall?.copyWith(
                      fontFamily: 'RedHatDisplay',
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: MosslySpace.s2),
                  Text(
                    isEmpty
                        ? 'Kebun kecilmu baru ditanam. Mulai dari satu langkah kecil, dan rekapnya akan tumbuh di sini.'
                        : 'Jejak hijau kamu bulan ini · ${_monthLabel(summary.month)}',
                    style: text.bodyMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: MosslySpace.s4),
                  Wrap(
                    spacing: MosslySpace.s2,
                    runSpacing: MosslySpace.s2,
                    children: [
                      _HeroChip(
                        icon: Icons.workspace_premium_outlined,
                        label: '${summary.badgesEarned} badge diraih',
                      ),
                      _HeroChip(
                        icon: Icons.local_fire_department_outlined,
                        label: summary.streakNow == 0
                            ? 'Streak belum dimulai'
                            : 'Streak ${summary.streakNow} hari',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroScenery extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sun = Offset(w * 0.88, h * 0.14);
    final ray = Paint()
      ..color = Colors.white.withAlpha(46)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = i * 3.14159265 / 8;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(sun + dir * (w * 0.1), sun + dir * (w * 0.17), ray);
    }
    canvas.drawCircle(sun, w * 0.085, Paint()..color = Colors.white.withAlpha(38));
    canvas.drawCircle(sun, w * 0.06, Paint()..color = const Color(0xFFFFF6DC));
    canvas.drawOval(Rect.fromLTWH(-w * 0.1, h * 0.86, w * 1.2, h * 0.5), Paint()..color = const Color(0xFF6F8F57));
    _tree(canvas, Offset(w * 0.87, h * 0.9), w * 0.16);
    _tree(canvas, Offset(w * 0.66, h * 0.92), w * 0.095);
  }

  void _tree(Canvas c, Offset base, double s) {
    final trunk = Paint()..color = const Color(0xFF7A5A3C);
    final canopy = Paint()..color = const Color(0xFFA9C58A);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(base.dx, base.dy - s * 0.25), width: s * 0.14, height: s * 0.5),
        const Radius.circular(2),
      ),
      trunk,
    );
    c.drawCircle(Offset(base.dx, base.dy - s * 0.75), s * 0.45, canopy);
    c.drawCircle(Offset(base.dx - s * 0.3, base.dy - s * 0.55), s * 0.3, canopy);
    c.drawCircle(Offset(base.dx + s * 0.3, base.dy - s * 0.55), s * 0.3, canopy);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MosslySpace.s4,
        vertical: MosslySpace.s2,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(89),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: MosslySpace.s2),
          Text(label, style: text.labelMedium?.copyWith(color: Colors.white)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.note,
    this.noteColor,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(MosslySpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withAlpha(40),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: MosslySpace.s4),
            Text(
              label,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: MosslySpace.s2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: MosslySpace.s2),
            Text(
              note,
              style: text.bodySmall?.copyWith(
                color: noteColor ?? scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(MosslySpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mulai dari sini', style: text.titleMedium),
            Text(
              'Empat langkah kecil untuk mengisi dashboard-mu',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: MosslySpace.s4),
            _StartTile(
              icon: Icons.place_outlined,
              color: _clay,
              title: 'Catat perjalanan pertama',
              subtitle: 'Lihat jejak emisimu',
            ),
            _StartTile(
              icon: Icons.local_fire_department_outlined,
              color: scheme.primary,
              title: 'Tambah habit pertama',
              subtitle: 'Bangun streak harian',
            ),
            _StartTile(
              icon: Icons.track_changes,
              color: _pink,
              title: 'Buat goal pertama',
              subtitle: 'Tentukan target dan deadline',
            ),
            _StartTile(
              icon: Icons.chat_bubble_outline,
              color: _clay,
              title: 'Sapa komunitas',
              subtitle: 'Bagikan cerita pertamamu',
            ),
          ],
        ),
      ),
    );
  }
}

class _StartTile extends StatelessWidget {
  const _StartTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: MosslySpace.s2),
      padding: const EdgeInsets.all(MosslySpace.s4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withAlpha(120),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(40),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(width: MosslySpace.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeCollection extends StatelessWidget {
  const _BadgeCollection({required this.overview});

  final BadgeOverview overview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MosslySpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MosslySpace.s4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Koleksi badge', style: text.titleMedium),
                  Text(
                    '${overview.earned} dari ${overview.total} diraih',
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MosslySpace.s4),
            SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: MosslySpace.s4),
                itemCount: overview.badges.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: MosslySpace.s4),
                itemBuilder: (context, index) =>
                    _BadgeItem(badge: overview.badges[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeItem extends StatelessWidget {
  const _BadgeItem({required this.badge});

  final DashboardBadge badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 110,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: badge.earned
                  ? scheme.primary.withAlpha(40)
                  : _clay.withAlpha(50),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              badge.earned ? Icons.emoji_events : Icons.lock_outline,
              size: 28,
              color: badge.earned ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: MosslySpace.s2),
          Text(
            badge.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: text.titleSmall,
          ),
          const SizedBox(height: MosslySpace.s2),
          Text(
            badge.earned ? 'Diraih' : badge.progress,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: MosslySpace.s2),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: badge.earned
                  ? 1.0
                  : (badge.percent / 100).clamp(0.0, 1.0).toDouble(),
            ),
          ),
        ],
      ),
    );
  }
}

String _monthLabel(String month) {
  const names = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final parts = month.split('-');
  final index = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (index == null || index < 1 || index > 12) {
    return month;
  }
  return '${names[index - 1]} ${parts[0]}';
}