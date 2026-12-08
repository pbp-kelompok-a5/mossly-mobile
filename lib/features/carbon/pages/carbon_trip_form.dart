import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme.dart';
import '../models/carbon_history.dart';
import '../models/carbon_journey.dart';
import '../services/carbon_service.dart';
import '../widgets/carbon_cards.dart';
import '../widgets/carbon_format.dart';
import '../widgets/carbon_location_search.dart';
import '../widgets/carbon_trip_map.dart';

typedef CarbonTripChange = ({CarbonJourney? saved, bool deleted});

class CarbonTripForm extends StatefulWidget {
  const CarbonTripForm({
    super.key,
    required this.service,
    required this.modes,
    this.preferredMode,
    this.journey,
  });

  final CarbonService service;
  final List<CarbonMode> modes;
  final String? preferredMode;
  final CarbonJourney? journey;

  @override
  State<CarbonTripForm> createState() => _CarbonTripFormState();
}

class _CarbonTripFormState extends State<CarbonTripForm> {
  late final TextEditingController _note;
  late DateTime _date;
  String? _mode;
  CarbonLocation? _origin;
  CarbonLocation? _destination;
  CarbonEstimate? _estimate;
  bool? _pickOrigin;
  bool _working = false;
  String? _error;
  String? _locationError;
  LatLng? _pendingPoint;

  DateTime get _today {
    final jakarta = DateTime.now().toUtc().add(const Duration(hours: 7));
    return DateTime(jakarta.year, jakarta.month, jakarta.day);
  }

  bool get _editing => widget.journey != null;

  @override
  void initState() {
    super.initState();
    final journey = widget.journey;
    _origin = journey?.origin;
    _destination = journey?.destination;
    _estimate = journey?.estimate;
    _mode = journey?.trip.modeCode ?? widget.preferredMode;
    _date = journey?.trip.date ?? _today;
    _note = TextEditingController(text: journey?.trip.note);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _changeRoute(VoidCallback update) {
    setState(() {
      update();
      _estimate = null;
      _error = null;
      _locationError = null;
    });
  }

  void _setLocation(bool origin, CarbonLocation location) {
    _changeRoute(() {
      if (origin) {
        _origin = location;
      } else {
        _destination = location;
      }
      _pickOrigin = null;
    });
  }

  Future<void> _search(bool origin) async {
    final location = await showModalBottomSheet<CarbonLocation>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CarbonLocationSearch(
        service: widget.service,
        title: origin ? 'Cari lokasi asal' : 'Cari lokasi tujuan',
      ),
    );
    if (mounted && location != null) _setLocation(origin, location);
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: _today,
      helpText: 'Pilih tanggal perjalanan',
    );
    if (mounted && date != null && date != _date) {
      _changeRoute(() => _date = date);
    }
  }

  Future<void> _perform(
    Future<void> Function() action, {
    bool pickingLocation = false,
  }) async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
      _locationError = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() {
          if (pickingLocation) {
            _locationError = carbonRequestError(error);
          } else {
            _error = carbonRequestError(error);
          }
        });
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _mapPick(LatLng point) async {
    final pickOrigin = _pickOrigin;
    if (pickOrigin == null || _working) return;
    _pendingPoint = point;
    await _perform(() async {
      final location = await widget.service.locationAt(point);
      if (mounted) _setLocation(pickOrigin, location);
    }, pickingLocation: true);
  }

  Future<void> _calculate() async {
    final origin = _origin;
    final destination = _destination;
    final mode = _mode;
    if (origin == null || destination == null || mode == null) {
      setState(
        () => _error = 'Pilih asal, tujuan, dan transportasi terlebih dahulu.',
      );
      return;
    }
    if (origin.point == destination.point) {
      setState(() => _error = 'Asal dan tujuan harus berbeda.');
      return;
    }
    await _perform(() async {
      final estimate = await widget.service.estimate(
        origin: origin,
        destination: destination,
        mode: mode,
        date: _date,
      );
      if (mounted) setState(() => _estimate = estimate);
    });
  }

  Future<void> _save() => _perform(() async {
    final saved = await widget.service.saveTrip(
      id: widget.journey?.trip.id,
      origin: _origin!,
      destination: _destination!,
      mode: _mode!,
      date: _date,
      note: _note.text.trim(),
    );
    if (mounted) {
      Navigator.pop<CarbonTripChange>(context, (saved: saved, deleted: false));
    }
  });

  Future<void> _delete() async {
    final trip = widget.journey!.trip;
    if (!await confirmCarbonDeletion(context, trip) || !mounted) return;
    await _perform(() async {
      await widget.service.deleteTrip(trip.id);
      if (mounted) {
        Navigator.pop<CarbonTripChange>(context, (saved: null, deleted: true));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final modes = widget.modes.where((mode) => mode.canRoute).toList();
    final existing = widget.journey?.trip;
    if (existing != null &&
        modes.every((mode) => mode.code != existing.modeCode)) {
      modes.add(
        CarbonMode(
          code: existing.modeCode,
          name: existing.modeName,
          canRoute: false,
        ),
      );
    }

    return PopScope(
      canPop: !_working,
      child: Theme(
        data: carbonTheme(context),
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            titleSpacing: carbonGutter,
            title: const CarbonBrand(),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _working ? null : () => Navigator.pop(context),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Kembali ke riwayat'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _editing ? 'Edit perjalanan.' : 'Catat perjalanan baru.',
                    style: const TextStyle(
                      fontFamily: 'RedHatDisplay',
                      fontWeight: FontWeight.w700,
                      fontSize: 26,
                      height: 1.15,
                      color: MosslyColors.moss800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _editing
                        ? 'Ubah detail perjalananmu, lalu hitung ulang estimasi jika rutenya berubah.'
                        : 'Pilih lokasi dan transportasi, lalu hitung estimasinya sebelum menyimpan.',
                    style: carbonText(13, color: MosslyColors.neutral600),
                  ),
                  const SizedBox(height: 20),
                  _card([
                    LayoutBuilder(
                      builder: (context, constraints) => Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          for (final origin in [true, false])
                            SizedBox(
                              width: (constraints.maxWidth - 12) / 2,
                              child: OutlinedButton(
                                onPressed: _working
                                    ? null
                                    : () => setState(() {
                                        _pickOrigin = _pickOrigin == origin
                                            ? null
                                            : origin;
                                        _error = null;
                                        _locationError = null;
                                        _pendingPoint = null;
                                      }),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: _pickOrigin == origin
                                      ? MosslyColors.moss100
                                      : null,
                                ),
                                child: Text(
                                  origin
                                      ? 'Pilih asal di peta'
                                      : 'Pilih tujuan di peta',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _pickOrigin == null
                          ? 'Pilih asal atau tujuan, lalu ketuk titik di peta.'
                          : 'Ketuk titik ${_pickOrigin! ? 'asal' : 'tujuan'} di peta.',
                      style: carbonText(13, color: MosslyColors.neutral600),
                    ),
                    const SizedBox(height: 12),
                    if (_working && _pickOrigin != null) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      Text(
                        'Mencari alamat titik yang dipilih…',
                        style: carbonText(13),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_locationError case final error?) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: carbonText(
                            14,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _working || _pendingPoint == null
                              ? null
                              : () => _mapPick(_pendingPoint!),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi titik ini'),
                        ),
                      ),
                    ],
                    CarbonTripMap(
                      origin: _origin,
                      destination: _destination,
                      estimate: _estimate,
                      onPick: _working ? null : _mapPick,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pencarian lokasi dan rute oleh Geoapify.',
                      style: carbonText(12, color: MosslyColors.neutral600),
                    ),
                    if (_working && _pickOrigin == null)
                      const LinearProgressIndicator(),
                  ]),
                  const SizedBox(height: 16),
                  _card([
                    Text(
                      'Detail perjalanan',
                      style: carbonText(20, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    _locationField(true, _origin),
                    const SizedBox(height: 12),
                    _locationField(false, _destination),
                    const SizedBox(height: 12),
                    _label('Transportasi *'),
                    if (modes.isEmpty)
                      const Text('Belum ada moda transportasi yang tersedia.'),
                    LayoutBuilder(
                      builder: (context, constraints) => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mode in modes)
                            SizedBox(
                              width: (constraints.maxWidth - 8) / 2,
                              child: _modeButton(mode),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _label('Tanggal perjalanan *'),
                    OutlinedButton.icon(
                      onPressed: _working ? null : _chooseDate,
                      icon: SvgPicture.asset('$carbonAssets/form-calendar.svg'),
                      label: Text(carbonDate(_date)),
                    ),
                    const SizedBox(height: 12),
                    _label('Catatan'),
                    TextField(
                      controller: _note,
                      enabled: !_working,
                      maxLength: 200,
                      minLines: 2,
                      maxLines: 4,
                      decoration: _decoration('Catatan opsional'),
                    ),
                    OutlinedButton(
                      onPressed: _working ? null : _calculate,
                      child: const Text('Hitung estimasi'),
                    ),
                    if (_error case final error?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: carbonText(
                              14,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    if (_estimate case final estimate?) ...[
                      const SizedBox(height: 12),
                      CarbonEstimateCard(estimate: estimate),
                    ] else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          'Jarak dan estimasi emisi akan muncul setelah rute dihitung.',
                          style: carbonText(13, color: MosslyColors.neutral600),
                        ),
                      ),
                    const SizedBox(height: 12),
                    _estimateNote(),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _working || _estimate == null ? null : _save,
                      child: Text(
                        _editing ? 'Simpan perubahan' : 'Simpan perjalanan',
                      ),
                    ),
                    if (_editing) ...[
                      OutlinedButton(
                        onPressed: _working
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                      TextButton.icon(
                        onPressed: _working ? null : _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus perjalanan ini'),
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 12),
                  Text(
                    'Referensi faktor emisi UK DESNZ/Defra 2023, revisi Juli 2023.',
                    style: carbonText(12, color: MosslyColors.neutral600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );

  Widget _label(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label, style: carbonText(13, weight: FontWeight.w600)),
  );

  InputDecoration _decoration(String label) => InputDecoration(
    hintText: label,
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: MosslyColors.sand300),
      borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
    ),
  );

  Widget _locationField(bool origin, CarbonLocation? location) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label(origin ? 'Asal *' : 'Tujuan *'),
      InkWell(
        onTap: _working ? null : () => _search(origin),
        borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
        child: InputDecorator(
          decoration: _decoration('').copyWith(
            prefixIcon: Center(
              widthFactor: 1,
              child: SvgPicture.asset('$carbonAssets/form-location.svg'),
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.all(8),
              child: TextButton(
                onPressed: _working ? null : () => _search(origin),
                style: TextButton.styleFrom(
                  backgroundColor: MosslyColors.moss50,
                ),
                child: const Text('Cari'),
              ),
            ),
          ),
          child: Text(
            location?.name ??
                (origin ? 'Dari mana kamu berangkat?' : 'Ke mana tujuanmu?'),
            style: carbonText(
              14,
              color: location == null ? MosslyColors.neutral600 : null,
            ),
          ),
        ),
      ),
    ],
  );

  Widget _modeButton(CarbonMode mode) {
    final selected = _mode == mode.code;
    final image = switch (mode.code) {
      'mobil' => 'car',
      'motor' => 'motor',
      'sepeda' => 'bike',
      'jalan' => 'walk',
      _ => null,
    };
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: _working || !mode.canRoute
            ? null
            : () {
                if (!selected) _changeRoute(() => _mode = mode.code);
              },
        style: OutlinedButton.styleFrom(
          backgroundColor: selected
              ? MosslyColors.moss100
              : MosslyColors.neutral0,
          side: BorderSide(
            color: selected ? MosslyColors.moss500 : MosslyColors.sand300,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        ),
        child: Column(
          children: [
            if (image == null)
              const Icon(Icons.route_outlined)
            else
              SvgPicture.asset('$carbonAssets/form-$image.svg'),
            const SizedBox(height: 4),
            Text(mode.name, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _estimateNote() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: MosslyColors.sand100,
      borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
      border: Border.all(color: MosslyColors.clay500),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SvgPicture.asset('$carbonAssets/form-alert.svg'),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ini estimasi, bukan angka pasti',
                style: carbonText(14, weight: FontWeight.w700),
              ),
              Text(
                'Estimasi hanya menghitung emisi langsung transportasi. Untuk sepeda dan jalan kaki, emisi langsungnya nol.',
                style: carbonText(13),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class CarbonEstimateCard extends StatelessWidget {
  const CarbonEstimateCard({super.key, required this.estimate});
  final CarbonEstimate estimate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: MosslyColors.moss100,
      borderRadius: BorderRadius.circular(MosslySpace.radiusLg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimasi perjalanan',
          style: carbonText(18, weight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _metric(
                'Jarak',
                '${carbonNumber(estimate.distanceKm, decimals: 2)} km',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _metric(
                'Emisi CO₂e',
                '${carbonNumber(estimate.emissionKg, decimals: 4)} kg',
              ),
            ),
          ],
        ),
        if (estimate.durationMinutes case final minutes?) ...[
          const SizedBox(height: 12),
          Text(
            'Estimasi waktu: ${carbonNumber(minutes)} menit',
            style: carbonText(12, color: MosslyColors.neutral600),
          ),
        ],
      ],
    ),
  );

  Widget _metric(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: carbonText(12, color: MosslyColors.neutral600)),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(value, style: carbonText(24, weight: FontWeight.w700)),
      ),
    ],
  );
}

Future<bool> confirmCarbonDeletion(
  BuildContext context,
  CarbonTrip trip,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: carbonTheme(context),
        child: AlertDialog(
          icon: CircleAvatar(
            radius: 30,
            backgroundColor: MosslyColors.red50,
            foregroundColor: MosslyColors.red500,
            child: const Icon(Icons.delete_outline),
          ),
          title: const Text('Hapus perjalanan ini?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Perjalanan ${trip.modeName} pada ${carbonDate(trip.date)} '
                  '(${trip.origin} ke ${trip.destination}) akan dihapus. '
                  'Ringkasan jarak dan emisi akan dihitung ulang.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: MosslyColors.red500,
                  ),
                  child: const Text('Ya, hapus'),
                ),
              ],
            ),
          ),
        ),
      ),
    ) ??
    false;
