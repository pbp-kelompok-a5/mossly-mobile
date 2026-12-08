import 'package:flutter/material.dart';

import '../models/community_thread.dart';
import 'community_theme.dart';

String communityCategoryLabel(String category) => switch (category) {
  'tips' => 'Tips',
  'achievement' => 'Pencapaian',
  'general' => 'Obrolan',
  _ => category,
};

String communityDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year} · $hour:$minute';
}

class ThreadAuthorHeader extends StatelessWidget {
  const ThreadAuthorHeader({super.key, required this.thread});
  final CommunityThread thread;
  @override
  Widget build(BuildContext context) => CommunityAuthorHeader(
    author: thread.author,
    publishedAt: thread.createdAt,
  );
}

class CommunityAuthorHeader extends StatelessWidget {
  const CommunityAuthorHeader({
    super.key,
    required this.author,
    this.publishedAt,
  });
  final CommunityAuthor author;
  final DateTime? publishedAt;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final icon = switch (author.avatar) {
      'leaf' => Icons.eco_outlined,
      'tree' => Icons.park_outlined,
      _ => Icons.spa_outlined,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: CommunityPalette.sage,
            border: Border.all(color: const Color(0xFFD4DEC4)),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(19),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(22),
            ),
          ),
          child: Icon(icon, size: 21, color: CommunityPalette.moss),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                author.displayName,
                style: text.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '@${author.username}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (publishedAt != null)
                      TextSpan(text: ' · ${communityDate(publishedAt!)}'),
                  ],
                ),
                style: text.bodySmall?.copyWith(
                  color: CommunityPalette.muted,
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ThreadLabels extends StatelessWidget {
  const ThreadLabels({super.key, required this.thread});
  final CommunityThread thread;
  @override
  Widget build(BuildContext context) {
    final (label, foreground, background, icon) = switch (thread.category) {
      'tips' => (
        'Tips hijau',
        const Color(0xFF51633A),
        const Color(0xFFEDF1E4),
        Icons.eco_outlined,
      ),
      'achievement' => (
        'Pencapaian',
        const Color(0xFF85581E),
        const Color(0xFFF3E4C5),
        Icons.auto_awesome_outlined,
      ),
      _ => (
        'Cerita & obrolan',
        const Color(0xFF68614E),
        const Color(0xFFEFEBE1),
        Icons.wb_sunny_outlined,
      ),
    };
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        if (thread.isAutoPost)
          Text(
            'Post otomatis',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: CommunityPalette.muted),
          ),
      ],
    );
  }
}

class ThreadStats extends StatelessWidget {
  const ThreadStats({
    super.key,
    required this.thread,
    this.onLike,
    this.onReply,
    this.pending = false,
  });
  final CommunityThread thread;
  final VoidCallback? onLike;
  final VoidCallback? onReply;
  final bool pending;
  @override
  Widget build(BuildContext context) {
    final color = thread.isLiked
        ? CommunityPalette.heart
        : CommunityPalette.muted;
    final button = TextButton.styleFrom(
      foregroundColor: CommunityPalette.muted,
      disabledForegroundColor: CommunityPalette.muted,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shape: const StadiumBorder(),
      textStyle: Theme.of(context).textTheme.labelMedium,
    );
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          label: thread.isLiked ? 'Hapus apresiasi' : 'Beri apresiasi',
          toggled: thread.isLiked,
          child: TextButton(
            onPressed: pending ? null : onLike,
            style: button.copyWith(
              backgroundColor: WidgetStatePropertyAll(
                thread.isLiked ? const Color(0xFFF8ECE5) : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    thread.isLiked ? Icons.favorite : Icons.favorite_border,
                    key: ValueKey(thread.isLiked),
                    size: 19,
                    color: color,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '${thread.likeCount} apresiasi',
                  style: TextStyle(color: color),
                ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: onReply,
          style: button,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chat_bubble_outline, size: 18),
              const SizedBox(width: 7),
              Text('${thread.replyCount} balasan'),
            ],
          ),
        ),
      ],
    );
  }
}

class ThreadCard extends StatefulWidget {
  const ThreadCard({
    super.key,
    required this.thread,
    required this.onTap,
    this.onLike,
    this.pending = false,
    this.selected = false,
  });
  final CommunityThread thread;
  final VoidCallback onTap;
  final VoidCallback? onLike;
  final bool pending;
  final bool selected;
  @override
  State<ThreadCard> createState() => _ThreadCardState();
}

class _ThreadCardState extends State<ThreadCard> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    final thread = widget.thread;
    final text = Theme.of(context).textTheme;
    const radius = BorderRadius.all(Radius.circular(22));
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: thread.isAutoPost ? const Color(0xFFFCF5E7) : Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: widget.selected
                ? CommunityPalette.moss
                : _hovered
                ? const Color(0xFFA7B48E)
                : CommunityPalette.line,
            width: widget.selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: CommunityPalette.line.withValues(alpha: .32),
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final roomy =
                      constraints.maxWidth >= 480 &&
                      MediaQuery.textScalerOf(context).scale(1) <= 1.2;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (roomy)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: ThreadAuthorHeader(thread: thread)),
                            const SizedBox(width: 16),
                            ThreadLabels(thread: thread),
                          ],
                        )
                      else ...[
                        ThreadAuthorHeader(thread: thread),
                        const SizedBox(height: 14),
                        ThreadLabels(thread: thread),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        thread.title,
                        style: text.titleLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        thread.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          color: CommunityPalette.muted,
                          height: 1.85,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(height: 1),
                      const SizedBox(height: 7),
                      ThreadStats(
                        thread: thread,
                        onLike: widget.onLike,
                        onReply: widget.onTap,
                        pending: widget.pending,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
