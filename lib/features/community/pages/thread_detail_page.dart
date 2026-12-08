import 'package:flutter/material.dart';

import '../models/community_reply.dart';
import '../models/community_thread.dart';
import '../services/community_cache.dart';
import '../services/community_controller.dart';
import '../services/community_service.dart';
import '../widgets/community_feedback.dart';
import '../widgets/thread_card.dart';
import '../widgets/community_theme.dart';
import 'thread_form_page.dart';

class ThreadDetailPage extends StatefulWidget {
  const ThreadDetailPage({
    super.key,
    required this.threadId,
    required this.controller,
    this.embedded = false,
    this.onDeleted,
  });
  final int threadId;
  final CommunityController controller;
  final bool embedded;
  final VoidCallback? onDeleted;
  @override
  State<ThreadDetailPage> createState() => _ThreadDetailPageState();
}

class _ThreadDetailPageState extends State<ThreadDetailPage> {
  final _reply = TextEditingController();
  final _replyForm = GlobalKey<FormState>();
  CommunityRead<CommunityThread>? _read;
  CommunityRead<CommunityReplies>? _replies;
  Object? _error;
  Object? _replyError;
  bool _loading = true;
  bool _loadingReplies = false;
  bool _sending = false;
  bool _deleting = false;
  int _generation = 0;
  int _replyGeneration = 0;
  int _page = 1;
  CommunityController get _controller => widget.controller;
  bool get _offline =>
      (_read?.offline ?? false) || (_replies?.offline ?? false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _replyGeneration++;
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final version = _controller.versionOf(widget.threadId);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final read = await _controller.service.readThread(widget.threadId);
      if (!mounted || generation != _generation) return;
      _controller.acceptRead(read.data, version);
      setState(() => _read = read);
      await _loadReplies(page: 1);
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = error;
          _read = null;
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadReplies({int? page}) async {
    final generation = ++_replyGeneration;
    final targetPage = page ?? _page;
    setState(() {
      _loadingReplies = true;
      _replyError = null;
    });
    try {
      final replies = await _controller.service.readReplies(
        widget.threadId,
        page: targetPage,
      );
      if (!mounted || generation != _replyGeneration) return;
      setState(() {
        _replies = replies;
        _page = targetPage;
      });
    } catch (error) {
      if (mounted && generation == _replyGeneration) {
        setState(() => _replyError = error);
      }
    } finally {
      if (mounted && generation == _replyGeneration) {
        setState(() => _loadingReplies = false);
      }
    }
  }

  void _message(Object error) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(communityErrorMessage(error))));
    }
  }

  Future<void> _like() async {
    try {
      await _controller.toggleLike(widget.threadId);
    } catch (error) {
      _message(error);
    }
  }

  Future<void> _sendReply() async {
    if (_sending || !_replyForm.currentState!.validate()) return;
    final draft = _reply.text;
    setState(() => _sending = true);
    try {
      await _controller.service.reply(widget.threadId, draft);
      if (!mounted) return;
      _reply.clear();
      // Keep a sent reply successful even if the subsequent refresh fails.
      final thread = _controller.threads[widget.threadId];
      if (thread != null) {
        _controller.accept(thread.copyWith(replyCount: thread.replyCount + 1));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Balasan berhasil dikirim.')),
      );
      await _load();
      await _controller.reload();
    } catch (error) {
      _message(error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(CommunityThread thread) async {
    final result = await Navigator.of(context).push<CommunityThread>(
      MaterialPageRoute(
        builder: (_) =>
            ThreadFormPage(service: _controller.service, thread: thread),
      ),
    );
    if (!mounted || result == null) return;
    _controller.accept(result);
    await _load();
    await _controller.reload(page: 1);
  }

  Future<void> _delete() async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => CommunityTheme(
        child: AlertDialog(
          title: const Text('Hapus cerita?'),
          content: const Text(
            'Cerita, apresiasi, dan semua balasannya akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus cerita'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await _controller.service.deleteThread(widget.threadId);
      _controller.remove(widget.threadId);
      if (!mounted) return;
      if (widget.embedded) {
        widget.onDeleted?.call();
      } else {
        Navigator.pop(context, true);
      }
    } catch (error) {
      _message(error);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _story(BuildContext context, CommunityThread thread) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        padding: EdgeInsets.all(constraints.maxWidth < 400 ? 20 : 28),
        decoration: BoxDecoration(
          color: CommunityPalette.paper,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: CommunityPalette.line),
          boxShadow: [
            BoxShadow(
              color: CommunityPalette.line.withValues(alpha: .3),
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ThreadLabels(thread: thread),
            const SizedBox(height: 18),
            SelectableText(
              thread.title,
              style: constraints.maxWidth >= 550
                  ? text.headlineMedium
                  : text.headlineSmall,
            ),
            const SizedBox(height: 20),
            ThreadAuthorHeader(thread: thread),
            if (thread.updatedAt.isAfter(thread.createdAt))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Diperbarui ${communityDate(thread.updatedAt)}',
                  style: text.bodySmall?.copyWith(
                    color: CommunityPalette.muted,
                  ),
                ),
              ),
            const SizedBox(height: 28),
            SelectableText(thread.body, style: text.bodyLarge),
            const SizedBox(height: 24),
            const Divider(height: 1),
            const SizedBox(height: 10),
            ThreadStats(
              thread: thread,
              onLike: _offline || _loading ? null : _like,
              pending: _controller.pendingLikes.contains(thread.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _replyCard(BuildContext context, CommunityReply reply) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: CommunityPalette.paper,
      border: Border.all(color: CommunityPalette.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommunityAuthorHeader(
          author: reply.author,
          publishedAt: reply.createdAt,
        ),
        const SizedBox(height: 14),
        Padding(
          padding: EdgeInsets.only(
            left: MediaQuery.textScalerOf(context).scale(1) <= 1.3 ? 53 : 0,
          ),
          child: SelectableText(
            reply.body,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );

  Widget _replyComposer(BuildContext context, bool busy) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: CommunityPalette.sage,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Form(
      key: _replyForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ikut menumbuhkan obrolan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _reply,
            enabled: !_offline && !_sending,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Balasanmu',
              hintText: 'Tambahkan semangat, ide, atau pengalamanmu…',
              alignLabelWithHint: true,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Balasan wajib diisi.'
                : null,
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _offline || busy ? null : _sendReply,
            icon: const Icon(Icons.send_outlined, size: 18),
            label: Text(_sending ? 'Mengirim…' : 'Kirim balasan'),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      CommunityTheme(child: Builder(builder: _buildDetail));

  Widget _buildDetail(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final thread = _controller.threads[widget.threadId];
      final owner = thread != null && _controller.userId == thread.author.id;
      final busy =
          _loading ||
          _sending ||
          _deleting ||
          _controller.pendingLikes.contains(widget.threadId);
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.embedded,
          title: const Text('Detail cerita'),
          actions: [
            IconButton(
              onPressed: busy ? null : _load,
              tooltip: 'Muat ulang cerita',
              icon: const Icon(Icons.refresh),
            ),
            if (owner && _read != null)
              PopupMenuButton<String>(
                enabled: !busy && !_offline,
                tooltip: 'Kelola cerita',
                onSelected: (action) {
                  if (action == 'edit') {
                    _edit(thread);
                  } else {
                    _delete();
                  }
                },
                itemBuilder: (_) => [
                  if (!thread.isAutoPost)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit cerita'),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus cerita'),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_loading)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Memuat cerita',
                      ),
                    if (_error != null)
                      CommunityFeedback(
                        title: 'Cerita belum bisa dimuat',
                        message: communityErrorMessage(_error!),
                        onRetry: _load,
                      )
                    else if (_read != null && thread != null) ...[
                      if (_offline)
                        CommunityOfflineNotice(
                          savedAt: _read!.offline
                              ? _read!.savedAt
                              : _replies!.savedAt,
                          onRetry: _load,
                        ),
                      _story(context, thread),
                      const SizedBox(height: 28),
                      Text(
                        'Obrolan yang bertumbuh · ${thread.replyCount}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      if (_loadingReplies) const LinearProgressIndicator(),
                      if (_replyError != null)
                        CommunityFeedback(
                          title: 'Balasan belum bisa dimuat',
                          message: communityErrorMessage(_replyError!),
                          onRetry: () => _loadReplies(),
                        ),
                      if (_replies != null &&
                          !_loadingReplies &&
                          _replyError == null) ...[
                        if (_replies!.data.replies.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              'Belum ada balasan. Jadi yang pertama menyapa!',
                            ),
                          ),
                        for (final reply in _replies!.data.replies)
                          _replyCard(context, reply),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Halaman $_page dari ${_replies!.data.pagination.totalPages}',
                            ),
                            if (_replies!.data.pagination.hasPrevious)
                              TextButton(
                                onPressed: _sending
                                    ? null
                                    : () => _loadReplies(page: _page - 1),
                                child: const Text('Balasan sebelumnya'),
                              ),
                            if (_replies!.data.pagination.hasNext)
                              TextButton(
                                onPressed: _sending
                                    ? null
                                    : () => _loadReplies(page: _page + 1),
                                child: const Text('Balasan berikutnya'),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      _replyComposer(context, busy),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
