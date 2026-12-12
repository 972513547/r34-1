import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/feed_query.dart';
import '../../data/models/video_detail.dart';
import '../../providers/video_providers.dart';

class VideoDetailPage extends ConsumerWidget {
  const VideoDetailPage({
    super.key,
    required this.pageUrl,
  });

  final String pageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pageUrl.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('详情')),
        body: const Center(child: Text('缺少详情地址，请从列表重新进入')),
      );
    }

    final async = ref.watch(detailProvider(pageUrl));

    return Scaffold(
      appBar: AppBar(title: const Text('详情')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$error', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(detailProvider(pageUrl)),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
        data: (detail) => _DetailBody(detail: detail),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.detail});

  final VideoDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(favoritesProvider).any((v) => v.id == detail.id);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                detail.thumbnailUrl.isEmpty
                    ? const ColoredBox(
                        color: AppTheme.card,
                        child: Icon(Icons.movie, size: 48),
                      )
                    : CachedNetworkImage(
                        imageUrl: detail.thumbnailUrl,
                        fit: BoxFit.cover,
                      ),
                ColoredBox(color: Colors.black38),
                Center(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => context.push(
                      '/play/${detail.id}?u=${Uri.encodeComponent(detail.pageUrl)}',
                    ),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('播放'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          detail.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            _meta(Icons.visibility, '${detail.views} 次观看'),
            _meta(Icons.schedule, detail.duration),
            if (detail.likes > 0) _meta(Icons.thumb_up, '${detail.likes} 赞'),
            if (detail.uploadDate.isNotEmpty)
              _meta(Icons.event, detail.uploadDate),
          ],
        ),
        if (detail.uploader.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            '上传者 ${detail.uploader}',
            style: const TextStyle(color: AppTheme.muted),
          ),
        ],
        if (detail.models.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '作者 ${detail.models.join(' / ')}',
            style: const TextStyle(color: AppTheme.muted),
          ),
        ],
        if (detail.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(detail.description),
        ],
        const SizedBox(height: 16),
        Text(
          '清晰度 ${detail.qualitySummary}',
          style: const TextStyle(color: AppTheme.muted, fontSize: 12),
        ),
        const SizedBox(height: 16),
        const Text('标签', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (detail.tags.isEmpty)
          const Text('无标签', style: TextStyle(color: AppTheme.muted))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in detail.tags)
                ActionChip(
                  label: Text(tag),
                  onPressed: () {
                    ref.read(searchFiltersProvider.notifier).state =
                        SearchFilters(keyword: tag);
                    context.go('/search');
                  },
                ),
            ],
          ),
        const SizedBox(height: 24),
        FilledButton.tonalIcon(
          onPressed: () =>
              ref.read(favoritesProvider.notifier).toggle(detail.toVideoModel()),
          icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
          label: Text(favorite ? '已收藏，点按取消' : '加入收藏'),
        ),
        const SizedBox(height: 12),
        const Text(
          '播放地址在打开播放页时从详情页实时解析，带时效令牌；过期后重新进入即可。',
          style: TextStyle(color: AppTheme.muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.accentSoft),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}
