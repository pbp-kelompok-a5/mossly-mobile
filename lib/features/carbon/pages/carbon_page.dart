import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../models/carbon_history.dart';
import '../models/carbon_journey.dart';
import '../services/carbon_service.dart';
import '../widgets/carbon_cards.dart';
import '../widgets/carbon_format.dart';
import 'carbon_trip_form.dart';

/// Kelola perjalanan Carbon yang tersimpan di Django.
class CarbonPage extends StatefulWidget {
  const CarbonPage({super.key});
  @override
  State<CarbonPage> createState() => _CarbonPageState();
}

class _CarbonPageState extends State<CarbonPage> {
  bool _changingTrip = false;
  CarbonService? _service;
  Future<_PageData>? _future;
  String _mode = '';
  int _page = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // IndexedStack membangun semua tab; muat Carbon ketika tabnya dibuka.
    if (_service == null && Visibility.of(context)) {
      _service = CarbonService(context.read<ApiClient>());
      _future = _load();
    }
  }

  Future<_PageData> _load() async {
    late final ({List<CarbonMode> modes, String? preferred}) options;
    late final CarbonHistory history;
    await Future.wait([
      _service!.getModeOptions().then((value) => options = value),
      _service!
          .getHistory(mode: _mode, page: _page)
          .then((value) => history = value),
    ]);
    return _PageData(options.modes, history, options.preferred);
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder menampilkan error; indikator refresh tetap selesai.
    }
  }

  void _filter({String? mode, int? page}) {
    _mode = mode ?? _mode;
    _page = page ?? 1;
    _reload();
  }

  Future<void> _tripAction(Future<void> Function() action) async {
    if (_changingTrip) return;
    setState(() => _changingTrip = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(carbonRequestError(error))));
      }
    } finally {
      if (mounted) setState(() => _changingTrip = false);
    }
  }

  Future<void> _openForm(_PageData data, {int? id}) => _tripAction(() async {
    var journey = switch (id) {
      final tripId? => await _service!.getTrip(tripId),
      null => null,
    };
    if (!mounted) return;
    while (true) {
      final result = await Navigator.of(context).push<CarbonTripChange>(
        MaterialPageRoute(
          builder: (_) => CarbonTripForm(
            service: _service!,
            modes: data.modes,
            preferredMode: data.preferredMode,
            journey: journey,
          ),
        ),
      );
      if (!mounted || result == null) return;
      await _afterChange(showNewest: result.saved != null && id == null);
      if (!mounted) return;
      if (result.deleted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Perjalanan dihapus.')));
        return;
      }
      if (!await _showSaved(result.saved!, edited: journey != null)) return;
      if (!mounted) return;
      journey = null;
      id = null;
    }
  });

  Future<void> _afterChange({bool showNewest = false}) async {
    _page = 1;
    if (showNewest) {
      _mode = '';
    }
    await _reload();
  }

  Future<void> _deleteTrip(CarbonTrip trip) => _tripAction(() async {
    if (!await confirmCarbonDeletion(context, trip) || !mounted) return;
    await _service!.deleteTrip(trip.id);
    if (!mounted) return;
    await _afterChange();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Perjalanan dihapus.')));
    }
  });

  Future<bool> _showSaved(
    CarbonJourney journey, {
    required bool edited,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: carbonTheme(context),
          child: AlertDialog(
            icon: const Icon(
              Icons.check_circle_outline,
              color: MosslyColors.moss500,
            ),
            title: Text(
              edited ? 'Perubahan tersimpan!' : 'Perjalanan tersimpan!',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${journey.trip.modeName} · ${journey.origin.name} ke ${journey.destination.name}, ${carbonDate(journey.trip.date)}',
                  ),
                  const SizedBox(height: 12),
                  CarbonEstimateCard(estimate: journey.estimate),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Catat lagi'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Lihat riwayat'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => _future == null
      ? const SizedBox.shrink()
      : Theme(
          data: carbonTheme(context),
          child: Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Theme.of(context).colorScheme.surface,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              toolbarHeight: 64,
              titleSpacing: carbonGutter,
              title: const CarbonBrand(),
              actions: [
                IconButton(
                  onPressed: _reload,
                  tooltip: 'Muat ulang riwayat',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: MosslyColors.moss500,
                  ),
                ),
                const SizedBox(width: MosslySpace.s2),
              ],
            ),
            body: RefreshIndicator(
              onRefresh: _reload,
              child: FutureBuilder<_PageData>(
                future: _future,
                builder: (context, snapshot) {
                  final loading =
                      snapshot.connectionState != ConnectionState.done;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          carbonGutter,
                          MosslySpace.s3,
                          carbonGutter,
                          MosslySpace.s8,
                        ),
                        children: [
                          Text(
                            'Carbon Tracker',
                            style: carbonText(26, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Setiap perjalanan punya jejak. Catat langkah kecilmu di sini.',
                            style: carbonText(
                              13,
                              color: MosslyColors.neutral600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (loading)
                            _loading()
                          else if (snapshot.hasError)
                            _error(snapshot.error)
                          else
                            ..._history(snapshot.requireData),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );

  Widget _loading() => Padding(
    padding: const EdgeInsets.all(MosslySpace.s8),
    child: Column(
      children: [
        const CircularProgressIndicator(
          semanticsLabel: 'Memuat riwayat perjalanan',
        ),
        const SizedBox(height: MosslySpace.s4),
        Text('Memuat jejak perjalananmu…', style: carbonText(14)),
      ],
    ),
  );

  Widget _error(Object? error) {
    final message = switch (error) {
      ApiException(statusCode: 401) =>
        'Sesi tidak valid atau sudah berakhir. Silakan login kembali.',
      ApiException(statusCode: 429) =>
        'Terlalu banyak permintaan. Tunggu sebentar, lalu coba lagi.',
      FormatException() =>
        'Data Carbon dari server belum sesuai. Coba muat ulang riwayat.',
      _ => 'Periksa koneksi dan ketersediaan server, lalu coba lagi.',
    };
    return Container(
      decoration: carbonCardDecoration(),
      padding: const EdgeInsets.all(MosslySpace.s6),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: MosslyColors.moss500,
            size: 36,
          ),
          const SizedBox(height: MosslySpace.s3),
          Text(
            'Riwayat belum dapat dimuat',
            textAlign: TextAlign.center,
            style: carbonText(20, weight: FontWeight.w600),
          ),
          const SizedBox(height: MosslySpace.s2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: carbonText(14, color: MosslyColors.neutral600),
          ),
          const SizedBox(height: MosslySpace.s4),
          FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  List<Widget> _history(_PageData data) {
    final history = data.history;
    return [
      CarbonSummaryCard(summary: history.summary),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _changingTrip ? null : () => _openForm(data),
        child: const Text('Catat perjalanan'),
      ),
      const SizedBox(height: 16),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: MosslySpace.s3,
        children: [
          const Text(
            'Riwayat perjalanan',
            style: TextStyle(
              fontFamily: 'RedHatDisplay',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: MosslyColors.moss800,
            ),
          ),
          Chip(
            label: Text('${history.summary.totalTrips}'),
            backgroundColor: MosslyColors.moss100,
            side: BorderSide.none,
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text('Filter transportasi', style: carbonText(12)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        key: ValueKey(_mode),
        initialValue: _mode,
        isExpanded: true,
        decoration: const InputDecoration(),
        style: carbonText(13),
        items: [
          const DropdownMenuItem(value: '', child: Text('Semua moda')),
          for (final mode in data.modes)
            DropdownMenuItem(value: mode.code, child: Text(mode.name)),
        ],
        onChanged: (value) {
          if (value != null && value != _mode) _filter(mode: value);
        },
      ),
      if (_mode.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: MosslySpace.s2),
          child: Text(
            'Ringkasan mengikuti filter transportasi.',
            style: carbonText(12, color: MosslyColors.neutral600),
          ),
        ),
      const SizedBox(height: MosslySpace.s4),
      if (history.trips.isEmpty)
        CarbonEmptyState(
          filtered: _mode.isNotEmpty,
          onClearFilter: () => _filter(mode: ''),
        )
      else ...[
        for (final trip in history.trips)
          Padding(
            padding: const EdgeInsets.only(bottom: MosslySpace.s4),
            child: CarbonTripCard(
              key: ValueKey(trip.id),
              trip: trip,
              onEdit: _changingTrip ? null : () => _openForm(data, id: trip.id),
              onDelete: _changingTrip ? null : () => _deleteTrip(trip),
            ),
          ),
        Text(
          history.pages == 1
              ? 'Menampilkan semua ${history.summary.totalTrips} perjalanan'
              : 'Menampilkan ${(history.page - 1) * history.perPage + 1}–${(history.page - 1) * history.perPage + history.trips.length} dari ${history.summary.totalTrips} perjalanan',
          textAlign: TextAlign.center,
          style: carbonText(12, color: MosslyColors.neutral400),
        ),
      ],
      if (history.pages > 1) ...[
        const SizedBox(height: MosslySpace.s4),
        Text(
          'Halaman ${history.page} dari ${history.pages}',
          textAlign: TextAlign.center,
          style: carbonText(13, color: MosslyColors.neutral600),
        ),
        const SizedBox(height: MosslySpace.s2),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: history.previousPage == null
                    ? null
                    : () => _filter(page: history.previousPage),
                child: const Text('Sebelumnya'),
              ),
            ),
            const SizedBox(width: MosslySpace.s3),
            Expanded(
              child: OutlinedButton(
                onPressed: history.nextPage == null
                    ? null
                    : () => _filter(page: history.nextPage),
                child: const Text('Berikutnya'),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: MosslySpace.s6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: MosslyColors.neutral600,
          ),
          const SizedBox(width: MosslySpace.s3),
          Expanded(
            child: Text(
              'Angka di atas adalah estimasi emisi langsung transportasi, bukan seluruh jejak karbonmu. Sepeda dan jalan kaki dihitung nol emisi langsung.',
              style: carbonText(12, color: MosslyColors.neutral600),
            ),
          ),
        ],
      ),
    ];
  }
}

class _PageData {
  const _PageData(this.modes, this.history, this.preferredMode);
  final List<CarbonMode> modes;
  final CarbonHistory history;
  final String? preferredMode;
}
