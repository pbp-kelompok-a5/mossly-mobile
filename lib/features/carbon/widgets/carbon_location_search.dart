import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../models/carbon_journey.dart';
import '../services/carbon_service.dart';
import 'carbon_cards.dart';

class CarbonLocationSearch extends StatefulWidget {
  const CarbonLocationSearch({
    super.key,
    required this.service,
    required this.title,
  });

  final CarbonService service;
  final String title;

  @override
  State<CarbonLocationSearch> createState() => _CarbonLocationSearchState();
}

class _CarbonLocationSearchState extends State<CarbonLocationSearch> {
  Timer? _debounce;
  int _revision = 0;
  bool _loading = false;
  bool _searched = false;
  String? _error;
  List<CarbonLocation> _results = [];
  String _query = '';

  void _changed(String input) {
    _debounce?.cancel();
    final query = input.trim();
    _query = query;
    final revision = ++_revision;
    setState(() {
      _loading = query.length >= 2;
      _searched = false;
      _results = [];
      _error = null;
    });
    if (!_loading) return;
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final results = await widget.service.searchLocations(query);
        if (!mounted || revision != _revision) return;
        setState(() => _results = results);
      } catch (error) {
        if (!mounted || revision != _revision) return;
        setState(() => _error = carbonRequestError(error));
      } finally {
        if (mounted && revision == _revision) {
          setState(() {
            _loading = false;
            _searched = true;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          TextField(
            autofocus: true,
            maxLength: 255,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Nama tempat atau alamat di Indonesia',
              counterText: '',
            ),
            onChanged: _changed,
            onSubmitted: _changed,
          ),
          const SizedBox(height: 12),
          if (_loading) const LinearProgressIndicator(),
          if (_error case final error?) ...[
            Text(
              error,
              style: carbonText(14, color: Theme.of(context).colorScheme.error),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _changed(_query),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ),
          ],
          if (_searched && _error == null && _results.isEmpty)
            Text(
              'Lokasi belum ditemukan. Coba nama atau alamat lain.',
              style: carbonText(14),
            ),
          if (_results.isNotEmpty)
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _results.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final location = _results[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.place_outlined,
                      color: MosslyColors.moss500,
                    ),
                    title: Text(location.name),
                    onTap: () => Navigator.pop(context, location),
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );
}
