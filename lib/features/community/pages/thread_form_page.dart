import 'dart:async';

import 'package:flutter/material.dart';

import '../models/community_thread.dart';
import '../services/community_service.dart';
import '../widgets/thread_card.dart';
import '../widgets/community_theme.dart';

/// A single composer; the server still requires both title and body.
class ThreadFormPage extends StatefulWidget {
  const ThreadFormPage({super.key, required this.service, this.thread});
  final CommunityService service;
  final CommunityThread? thread;
  @override
  State<ThreadFormPage> createState() => _ThreadFormPageState();
}

class _ThreadFormPageState extends State<ThreadFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  late String _category;
  CommunityAuthor? _author;
  bool _saving = false;
  bool _allowPop = false;
  bool _closing = false;
  String? _error;

  bool get _editing => widget.thread != null;
  int get _bodyLength => _body.text.runes.length;
  bool get _canSubmit =>
      _title.text.trim().isNotEmpty &&
      _body.text.trim().isNotEmpty &&
      _title.text.runes.length <= 255 &&
      _bodyLength <= 5000 &&
      !_saving;
  bool get _dirty =>
      _title.text != (widget.thread?.title ?? '') ||
      _body.text != (widget.thread?.body ?? '') ||
      _category != (widget.thread?.category ?? 'general');

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.thread?.title)
      ..addListener(_changed);
    _body = TextEditingController(text: widget.thread?.body)
      ..addListener(_changed);
    _category = widget.thread?.category ?? 'general';
    _author = widget.thread?.author;
    if (_author == null) unawaited(_loadAuthor());
  }

  Future<void> _loadAuthor() async {
    try {
      final author = await widget.service.getCurrentAuthor();
      if (mounted) setState(() => _author = author);
    } catch (_) {
      // Writing remains available if the optional identity header cannot load.
    }
  }

  void _changed() {
    setState(() => _error = null);
  }

  @override
  void dispose() {
    _title.removeListener(_changed);
    _body.removeListener(_changed);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _leave([CommunityThread? result]) async {
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop(result);
  }

  Future<void> _close() async {
    if (_saving || _closing) return;
    if (!_dirty) {
      await _leave();
      return;
    }
    _closing = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => CommunityTheme(
        child: AlertDialog(
          title: const Text('Buang draf cerita?'),
          content: const Text('Perubahan yang belum diposting akan hilang.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Lanjut menulis'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buang draf'),
            ),
          ],
        ),
      ),
    );
    _closing = false;
    if (mounted && discard == true) await _leave();
  }

  Future<void> _save() async {
    if (!_canSubmit || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.service.saveThread(
        id: widget.thread?.id,
        title: _title.text,
        body: _body.text,
        category: _category,
      );
      if (mounted) await _leave(saved);
    } catch (error) {
      if (mounted) setState(() => _error = communityErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      CommunityTheme(child: Builder(builder: _buildComposer));

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
  }) {
    final radius = BorderRadius.circular(16);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: const Color(0xFFFFFEFA),
      counterText: '',
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0xFFCFD4C1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0xFFCFD4C1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: CommunityPalette.moss, width: 1.5),
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: _allowPop || (!_saving && !_dirty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          leading: IconButton(
            key: const ValueKey('close-thread-composer'),
            onPressed: _saving ? null : _close,
            tooltip: 'Tutup composer',
            icon: const Icon(Icons.close),
          ),
          title: Text(
            _editing ? 'Edit cerita' : 'Cerita baru',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton(
                key: const ValueKey('publish-thread'),
                onPressed: _canSubmit ? _save : null,
                style: FilledButton.styleFrom(
                  backgroundColor: CommunityPalette.ochre,
                  foregroundColor: CommunityPalette.paper,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CommunityPalette.paper,
                          semanticsLabel: 'Menyimpan cerita',
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_editing ? 'Simpan' : 'Posting'),
                          const SizedBox(width: 6),
                          const Icon(Icons.north_east, size: 16),
                        ],
                      ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(16, wide ? 24 : 16, 16, 24),
                    children: [
                      Container(
                        key: const ValueKey('thread-composer-card'),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: scheme.outlineVariant),
                          boxShadow: [
                            BoxShadow(
                              color: CommunityPalette.line.withValues(
                                alpha: .35,
                              ),
                              offset: const Offset(0, 5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        padding: EdgeInsets.all(wide ? 28 : 20),
                        child: Form(
                          key: _form,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_author != null)
                                CommunityAuthorHeader(author: _author!)
                              else
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: scheme.primaryContainer,
                                      child: Icon(
                                        Icons.spa_outlined,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Kamu', style: text.titleSmall),
                                          Text(
                                            'Anggota komunitas Mossly',
                                            style: text.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 20),
                              TextFormField(
                                key: const ValueKey('thread-title'),
                                controller: _title,
                                enabled: !_saving,
                                maxLength: 255,
                                maxLines: 2,
                                minLines: 1,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                textInputAction: TextInputAction.next,
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                decoration: _fieldDecoration(
                                  label: 'Judul cerita',
                                  hint: 'Beri judul singkat',
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Tambahkan judul cerita.'
                                    : value.runes.length > 255
                                    ? 'Judul maksimal 255 karakter.'
                                    : null,
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                key: const ValueKey('thread-body'),
                                controller: _body,
                                enabled: !_saving,
                                maxLength: 5000,
                                minLines: 5,
                                maxLines: null,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                keyboardType: TextInputType.multiline,
                                style: text.bodyLarge?.copyWith(height: 1.65),
                                decoration: _fieldDecoration(
                                  label: 'Ceritamu',
                                  hint: 'Apa yang ingin kamu bagikan?',
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Tulis ceritamu sebelum memposting.'
                                    : value.runes.length > 5000
                                    ? 'Isi cerita maksimal 5000 karakter.'
                                    : null,
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Kategori',
                                    style: text.labelMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  for (final category in ['general', 'tips'])
                                    ChoiceChip(
                                      label: Text(
                                        communityCategoryLabel(category),
                                      ),
                                      selected: _category == category,
                                      showCheckmark: false,
                                      labelStyle: text.labelMedium?.copyWith(
                                        color: _category == category
                                            ? CommunityPalette.paper
                                            : CommunityPalette.ink,
                                      ),
                                      onSelected: _saving
                                          ? null
                                          : (_) => setState(() {
                                              _category = category;
                                              _error = null;
                                            }),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Divider(height: 1, color: scheme.outlineVariant),
                              const SizedBox(height: 16),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 16,
                                runSpacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.people_outline,
                                        size: 17,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Semua anggota Mossly',
                                          style: text.labelMedium?.copyWith(
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Semantics(
                                    label: '$_bodyLength dari 5000 karakter',
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            value: (_bodyLength / 5000)
                                                .clamp(0, 1)
                                                .toDouble(),
                                            strokeWidth: 2,
                                            backgroundColor:
                                                scheme.outlineVariant,
                                            color: _bodyLength > 4500
                                                ? scheme.error
                                                : scheme.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '$_bodyLength/5000',
                                          style: text.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              AnimatedSize(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                alignment: Alignment.topCenter,
                                child: _error == null
                                    ? const SizedBox.shrink()
                                    : Padding(
                                        padding: const EdgeInsets.only(top: 20),
                                        child: Semantics(
                                          liveRegion: true,
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: scheme.errorContainer,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              _error!,
                                              style: text.bodyMedium?.copyWith(
                                                color: scheme.onErrorContainer,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
