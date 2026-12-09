import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../models/community_thread.dart';
import '../services/community_cache.dart';
import '../services/community_controller.dart';
import '../services/community_service.dart';
import '../widgets/community_feedback.dart';
import '../widgets/community_theme.dart';
import '../widgets/thread_card.dart';
import 'thread_detail_page.dart';
import 'thread_form_page.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});
  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  CommunityController? _controller;
  Timer? _debounce;
  int? _selectedId;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller == null) {
      final session = context.read<Session>();
      final scope = session.communityCacheScope;
      _controller = CommunityController(
        CommunityService(
          context.read<ApiClient>(),
          cache: scope == null
              ? null
              : CommunityCache(
                  scope,
                  isActive: () =>
                      session.communityCacheScope == scope &&
                      session.isLoggedIn,
                ),
        ),
      );
    }
    if (!_started && Visibility.of(context)) {
      _started = true;
      unawaited(_controller!.loadIdentity());
      unawaited(_controller!.reload());
    }
  }

  void _filterAuthor() {
    _debounce?.cancel();
    if (_search.text.trim() == _controller!.author) return;
    _selectedId = null;
    _controller!.reload(author: _search.text.trim(), page: 1);
  }

  Future<void> _refresh() async {
    await _controller!.loadIdentity();
    await _controller!.reload();
  }

  Future<void> _compose() async {
    final result = await Navigator.of(context).push<CommunityThread>(
      MaterialPageRoute(
        builder: (_) => ThreadFormPage(service: _controller!.service),
      ),
    );
    if (!mounted || result == null) return;
    _controller!.accept(result);
    _search.clear();
    _selectedId = result.id;
    await _controller!.reload(category: '', author: '', page: 1);
  }

  Future<void> _open(int id, bool wide) async {
    if (wide) {
      setState(() => _selectedId = id);
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ThreadDetailPage(threadId: id, controller: _controller!),
      ),
    );
    if (mounted) await _controller!.reload(page: 1);
  }

  Future<void> _like(int id) async {
    try {
      await _controller!.toggleLike(id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(communityErrorMessage(error))));
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CommunityTheme(child: Builder(builder: _buildCommunity));

  Widget _buildCommunity(BuildContext context) {
    if (!_started) return const SizedBox.shrink();
    final controller = _controller!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 1000 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.5;
          final offline = controller.feed?.offline ?? false;
          final feed = Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              toolbarHeight: 64,
              titleSpacing: 20,
              title: Row(
                children: [
                  Image.asset(
                    'assets/branding/mossly-mark.png',
                    width: 36,
                    height: 36,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'mossly',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'RedHatDisplay',
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: MosslyColors.moss800,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  onPressed: controller.loading ? null : _refresh,
                  tooltip: 'Muat ulang komunitas',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: MosslyColors.moss500,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: offline ? null : _compose,
              backgroundColor: CommunityPalette.ochre,
              foregroundColor: CommunityPalette.paper,
              shape: const StadiumBorder(),
              elevation: 2,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Bagikan cerita'),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: CustomScrollView(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(child: _header(context)),
                        if (controller.loading)
                          const SliverToBoxAdapter(
                            child: LinearProgressIndicator(),
                          ),
                        if (offline &&
                            !controller.loading &&
                            controller.error == null)
                          SliverToBoxAdapter(
                            child: CommunityOfflineNotice(
                              savedAt: controller.feed!.savedAt,
                              onRetry: _refresh,
                            ),
                          ),
                        if (controller.error != null)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: CommunityFeedback(
                              title: 'Cerita belum bisa dimuat',
                              message: communityErrorMessage(controller.error!),
                              onRetry: () => controller.reload(),
                            ),
                          )
                        else if (!controller.loading &&
                            controller.feed?.data.threads.isEmpty == true)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: CommunityFeedback(
                              title: 'Belum ada cerita',
                              message: 'Coba kategori atau penulis lain, atau bagikan cerita pertamamu.',
                            ),
                          )
                        else if (controller.feed != null &&
                            !controller.loading) ...[
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverList.builder(
                              itemCount: controller.feed!.data.threads.length,
                              itemBuilder: (context, index) {
                                final original =
                                    controller.feed!.data.threads[index];
                                final thread = controller.threads[original.id];
                                if (thread == null) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: TweenAnimationBuilder<double>(
                                    key: ValueKey(thread.id),
                                    tween: Tween(begin: 0, end: 1),
                                    curve: Curves.easeOutCubic,
                                    duration:
                                        MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 260),
                                    builder: (context, value, child) => Opacity(
                                      opacity: value,
                                      child: Transform.translate(
                                        offset: Offset(0, 12 * (1 - value)),
                                        child: child,
                                      ),
                                    ),
                                    child: ThreadCard(
                                      thread: thread,
                                      selected:
                                          wide && _selectedId == thread.id,
                                      onTap: () => _open(thread.id, wide),
                                      onLike: offline
                                          ? null
                                          : () => _like(thread.id),
                                      pending: controller.pendingLikes.contains(
                                        thread.id,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                8,
                                16,
                                100,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Halaman ${controller.feed!.data.pagination.page} dari ${controller.feed!.data.pagination.totalPages}',
                                  ),
                                  OutlinedButton(
                                    onPressed:
                                        controller
                                            .feed!
                                            .data
                                            .pagination
                                            .hasPrevious
                                        ? () => controller.reload(
                                            page: controller.page - 1,
                                          )
                                        : null,
                                    child: const Text('Sebelumnya'),
                                  ),
                                  OutlinedButton(
                                    onPressed:
                                        controller.feed!.data.pagination.hasNext
                                        ? () => controller.reload(
                                            page: controller.page + 1,
                                          )
                                        : null,
                                    child: const Text('Selanjutnya'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          if (!wide) return feed;
          return Row(
            children: [
              Expanded(flex: 5, child: feed),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 6,
                child: _selectedId == null
                    ? const Scaffold(
                        body: Center(
                          child: CommunityFeedback(
                            title: 'Pilih cerita untuk mulai membaca',
                            message: 'Baca dan ikuti obrolan tanpa meninggalkan feed.',
                          ),
                        ),
                      )
                    : ThreadDetailPage(
                        key: ValueKey(_selectedId),
                        threadId: _selectedId!,
                        controller: controller,
                        embedded: true,
                        onDeleted: () {
                          setState(() => _selectedId = null);
                          controller.reload(page: 1);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    final controller = _controller!;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sustainability Community',
            style: text.labelSmall?.copyWith(
              color: CommunityPalette.moss,
              letterSpacing: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Tumbuh bareng,\n'),
                TextSpan(
                  text: 'mulai dari cerita kecil.',
                  style: const TextStyle(color: CommunityPalette.ochre),
                ),
              ],
            ),
            style: text.headlineMedium,
          ),
          const SizedBox(height: 14),
          Text(
            'Tempat berbagi tips, merayakan langkah baik, dan menemukan teman seperjalanan.',
            style: text.bodyMedium?.copyWith(color: CommunityPalette.muted),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Obrolan di kebun', style: text.titleLarge),
              Text(
                '↓ Terbaru dulu',
                style: text.labelSmall?.copyWith(color: CommunityPalette.muted),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in ['', 'tips', 'general', 'achievement'])
                ChoiceChip(
                  label: Text(
                    category.isEmpty
                        ? 'Semua'
                        : communityCategoryLabel(category),
                  ),
                  selected: controller.category == category,
                  showCheckmark: false,
                  labelStyle: text.labelMedium?.copyWith(
                    color: controller.category == category
                        ? CommunityPalette.paper
                        : CommunityPalette.ink,
                  ),
                  onSelected: (_) {
                    if (category == controller.category) return;
                    _debounce?.cancel();
                    _selectedId = null;
                    controller.reload(
                      category: category,
                      author: _search.text.trim(),
                      page: 1,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 400),
                _filterAuthor,
              );
            },
            onSubmitted: (_) => _filterAuthor(),
            decoration: InputDecoration(
              labelText: 'Cari username penulis',
              prefixIcon: const Icon(Icons.person_search_outlined),
              suffixIcon: IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _search.clear();
                  _filterAuthor();
                },
                icon: const Icon(Icons.close),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
