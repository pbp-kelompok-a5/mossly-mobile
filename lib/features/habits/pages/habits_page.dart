import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/goal.dart';
import '../models/habit.dart';
import '../services/habit_service.dart';
import '../widgets/async_states.dart';
import '../widgets/goal_card.dart';
import '../widgets/goal_sheets.dart';
import '../widgets/habit_tile.dart';
import '../widgets/habit_ui.dart';
import 'goal_form_page.dart';
import 'habit_form_page.dart';

/// Halaman utama modul Sustainable Habit & Goal Tracker
///
/// Dua tab: Habit (GET /habits/) dan Goal (GET /goals/)
/// Setiap tab memuat datanya sendiri dengan FutureBuilder dan bisa ditarik untuk memuat ulang
class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: habitsTheme(context),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    MosslySpace.s6,
                    MosslySpace.s4,
                    MosslySpace.s6,
                    MosslySpace.s4,
                  ),
                  child: HabitsBrand(),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MosslySpace.s6,
                  ),
                  child: Text('Habit & Goal', style: habitsHeading(32)),
                ),
                const Padding(
                  padding: EdgeInsets.all(MosslySpace.s6),
                  child: _PillTabBar(),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _AsyncTab<HabitOverview>(
                        load: (service) => service.fetchHabits(),
                        builder: (overview, reload) =>
                            _HabitTab(overview: overview, reload: reload),
                      ),
                      _AsyncTab<List<Goal>>(
                        load: (service) => service.fetchGoals(),
                        builder: (goals, reload) =>
                            _GoalTab(goals: goals, reload: reload),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// TabBar berbentuk pil: tab aktif berlatar hijau
class _PillTabBar extends StatelessWidget {
  const _PillTabBar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(MosslySpace.s1),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(MosslySpace.radiusLg),
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: scheme.onPrimary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontWeight: FontWeight.w700,
        ),
        indicator: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
        ),
        tabs: const [
          Tab(text: 'Habit'),
          Tab(text: 'Goal'),
        ],
      ),
    );
  }
}

/// Fungsi untuk memuat ulang isi tab setelah suatu aksi (check-in, simpan, dll.)
typedef Reload = Future<void> Function();

/// Satu tab yang memuat data dari server, kondisi: memuat / gagal / berisi
class _AsyncTab<T> extends StatefulWidget {
  const _AsyncTab({super.key, required this.load, required this.builder});

  /// Fungsi service yang dipanggil
  final Future<T> Function(HabitService service) load;
  final Widget Function(T data, Reload reload) builder;

  @override
  State<_AsyncTab<T>> createState() => _AsyncTabState<T>();
}

class _AsyncTabState<T> extends State<_AsyncTab<T>>
    with AutomaticKeepAliveClientMixin {
  // Future disimpan di State, bukan dibuat di build(), supaya request tidak kekirim ulang tiap widget di-rebuild
  Future<T>? _future;

  // Data tidak hilang (dan tidak dimuat ulang) saat berpindah tab Habit/Goal
  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // HomeShell memakai IndexedStack yang membangun semua tab sekaligus
    // Visibility.of bernilai false selama tab Habit belum dibuka
    // Request pertama baru dikirim saat halaman ini dibuka, Flutter memanggil didChangeDependencies
    if (_future == null && Visibility.of(context)) {
      _future = widget.load(HabitService.of(context));
    }
  }

  /// Dipanggil oleh RefreshIndicator, tombol "Coba lagi", dan setelah aksi
  Future<void> _reload() {
    if (!mounted) return Future.value();
    final future = widget.load(HabitService.of(context));
    setState(() {
      _future = future;
    });
    // Penunggu (RefreshIndicator dll.) cukup tahu kapan selesai; error ditampilkan FutureBuilder
    return future.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // wajib untuk AutomaticKeepAliveClientMixin
    return RefreshIndicator(
      onRefresh: _reload,
      child: FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          // none: tab belum pernah terlihat, belum ada request
          if (snapshot.connectionState == ConnectionState.none) {
            return const SizedBox.shrink();
          }
          final waiting = snapshot.connectionState != ConnectionState.done;
          // Saat memuat ulang, FutureBuilder masih menyimpan data lama:
          // tampilkan data itu supaya daftar tidak berkedip
          if (waiting && !snapshot.hasData) {
            return const LoadingState();
          }
          if (!waiting && snapshot.hasError) {
            return ErrorState(message: '${snapshot.error}', onRetry: _reload);
          }
          return widget.builder(snapshot.data as T, _reload);
        },
      ),
    );
  }
}

/// Isi tab Habit: tanggal, ringkasan, daftar habit, tombol tambah, tips
class _HabitTab extends StatelessWidget {
  const _HabitTab({required this.overview, required this.reload});

  final HabitOverview overview;
  final Reload reload;

  /// Ketuk lingkaran: check-in kalau belum, batalkan kalau sudah
  Future<void> _toggle(BuildContext context, Habit habit) async {
    final service = HabitService.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (habit.isDoneToday) {
        await service.undoCheckIn(habit.id);
      } else {
        final result = await service.checkIn(habit.id);
        if (result.milestones.isNotEmpty) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Hebat! Streak ${result.milestones.last} hari tercapai.',
              ),
            ),
          );
        }
      }
      await reload();
    } on HabitServiceException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  /// Buka form habit; tanpa [habit] berarti tambah baru
  Future<void> _openForm(BuildContext context, [Habit? habit]) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => HabitFormPage(habit: habit)),
    );
    if (result == null) return;
    await reload();
    if (result is Habit && context.mounted) {
      await showDoneDialog(
        context,
        title: 'Habit dibuat!',
        message:
            '“${result.name}” sudah masuk daftar. Check-in hari ini untuk '
            'memulai streak pertamamu.',
        button: 'Oke, siap',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final habits = overview.habits;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        MosslySpace.s6,
        0,
        MosslySpace.s6,
        MosslySpace.s8,
      ),
      children: [
        _TodaySummary(overview: overview),
        const SizedBox(height: MosslySpace.s4),
        if (habits.isEmpty)
          const _EmptyNote(
            title: 'Belum ada habit',
            message: 'Tambah habit pertamamu untuk mulai membangun streak.',
          ),
        for (final habit in habits) ...[
          HabitTile(
            habit: habit,
            onToggle: () => _toggle(context, habit),
            onEdit: () => _openForm(context, habit),
          ),
          const SizedBox(height: MosslySpace.s3),
        ],
        const SizedBox(height: MosslySpace.s2),
        OutlinedButton.icon(
          onPressed: () => _openForm(context),
          icon: const Icon(Icons.add),
          label: const Text('Tambah habit'),
        ),
        const SizedBox(height: MosslySpace.s4),
      ],
    );
  }
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({required this.overview});

  final HabitOverview overview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final scheduled = overview.scheduledToday;
    final done = overview.doneToday;
    return Container(
      padding: const EdgeInsets.all(MosslySpace.s4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dayMonthLong(overview.date),
            style: text.labelLarge?.copyWith(color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: MosslySpace.s1),
          Text(
            scheduled == 0
                ? 'Tidak ada habit terjadwal'
                : '$done dari $scheduled habit selesai',
            style: habitsHeading(22),
          ),
          if (scheduled > 0) ...[
            const SizedBox(height: MosslySpace.s3),
            ClipRRect(
              borderRadius: BorderRadius.circular(MosslySpace.radiusSm),
              child: LinearProgressIndicator(
                value: done / scheduled,
                minHeight: MosslySpace.s2,
                backgroundColor: scheme.surfaceContainerLowest,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Isi tab Goal: sapaan, goal aktif, tombol buat goal, goal yang sudah lewat
class _GoalTab extends StatelessWidget {
  const _GoalTab({required this.goals, required this.reload});

  final List<Goal> goals;
  final Reload reload;

  Future<void> _logProgress(BuildContext context, Goal goal) async {
    final completed = await showProgressSheet(context, goal);
    if (completed == null) return;
    await reload();
    if (!context.mounted) return;
    if (completed) {
      await showDoneDialog(
        context,
        title: 'Goal tercapai!',
        message:
            '“${goal.title}” selesai. Pencapaian ini tercatat di Dashboard.',
        button: 'Mantap',
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Progres tersimpan.')));
    }
  }

  Future<void> _openChecklist(BuildContext context, Goal goal) async {
    await showChecklistSheet(context, goal);
    await reload();
  }

  Future<void> _create(BuildContext context) async {
    final goal = await Navigator.push<Goal>(
      context,
      MaterialPageRoute(builder: (_) => const GoalFormPage()),
    );
    if (goal == null) return;
    await reload();
    if (!context.mounted) return;
    await showDoneDialog(
      context,
      title: 'Goal dibuat!',
      message:
          '“${goal.title}” aktif sampai ${dateLong(goal.deadline)}. '
          'Catat progresmu sedikit demi sedikit.',
      button: 'Oke, siap',
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final active = [
      for (final g in goals)
        if (g.status == GoalStatus.active) g,
    ];
    final finished = [
      for (final g in goals)
        if (g.status != GoalStatus.active) g,
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        MosslySpace.s6,
        0,
        MosslySpace.s6,
        MosslySpace.s8,
      ),
      children: [
        Text('Goal kamu, semangat ya!', style: habitsHeading(22)),
        const SizedBox(height: MosslySpace.s1),
        Text(
          '${active.length} goal aktif',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: MosslySpace.s4),
        if (goals.isEmpty)
          const _EmptyNote(
            title: 'Belum ada goal',
            message: 'Buat satu target kecil untuk bumi.',
          ),
        for (final goal in active) ...[
          GoalCard(
            goal: goal,
            onLogProgress: () => _logProgress(context, goal),
            onChecklist: () => _openChecklist(context, goal),
          ),
          const SizedBox(height: MosslySpace.s3),
        ],
        const SizedBox(height: MosslySpace.s2),
        FilledButton.icon(
          onPressed: () => _create(context),
          icon: const Icon(Icons.add),
          label: const Text('Buat goal baru'),
        ),
        if (finished.isNotEmpty) ...[
          const SizedBox(height: MosslySpace.s6),
          Text('Riwayat goal', style: habitsHeading(20)),
          const SizedBox(height: MosslySpace.s3),
          for (final goal in finished) ...[
            // Goal tidak aktif: hanya bisa melihat checklist
            GoalCard(
              goal: goal,
              onChecklist: () => _openChecklist(context, goal),
            ),
            const SizedBox(height: MosslySpace.s3),
          ],
        ],
        const SizedBox(height: MosslySpace.s4),
        Text(
          'Mengubah atau menghapus goal bisa dilakukan di situs web Mossly.',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Pesan kosong di dalam daftar (tombol tambah tetap terlihat di bawahnya)
class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(MosslySpace.s6),
      margin: const EdgeInsets.only(bottom: MosslySpace.s3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
      ),
      child: Column(
        children: [
          Icon(Icons.eco_outlined, size: 40, color: scheme.primary),
          const SizedBox(height: MosslySpace.s3),
          Text(title, style: text.titleMedium),
          const SizedBox(height: MosslySpace.s1),
          Text(
            message,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
