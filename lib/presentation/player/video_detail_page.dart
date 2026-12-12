import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/feed_query.dart';
import '../../data/models/video_detail.dart';
import '../../providers/history_providers.dart';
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
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _DetailError(
          message: '$error',
          onRetry: () => ref.invalidate(detailProvider(pageUrl)),
        ),
        data: (detail) => _DetailView(detail: detail),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('重试')),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailView extends ConsumerStatefulWidget {
  const _DetailView({required this.detail});

  final VideoDetail detail;

  @override
  ConsumerState<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends ConsumerState<_DetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  bool _descriptionOpen = false;

  @override
  void initState() {
    super.initState();
    // Opening the detail page is what counts as a view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(historyProvider.notifier).record(widget.detail.toVideoModel());
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _openPlayer() {
    final detail = widget.detail;
    context.push('/play/${detail.id}?u=${Uri.encodeComponent(detail.pageUrl)}');
  }

  void _searchTag(String tag) {
    ref.read(searchFiltersProvider.notifier).state = SearchFilters(keyword: tag);
    context.go('/search');
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final favorite = ref.watch(favoritesProvider).any((v) => v.id == detail.id);

    return Stack(
      children: [
        if (detail.thumbnailUrl.isNotEmpty)
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: detail.thumbnailUrl,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) =>
                  const ColoredBox(color: Colors.black),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.35),
                  Colors.black.withOpacity(0.85),
                  Colors.black,
                ],
                stops: const [0, 0.45, 0.75],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              _topBar(context, favorite),
              Expanded(
                child: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    SliverToBoxAdapter(child: _cover(context, detail)),
                    SliverToBoxAdapter(child: _titleBlock(detail)),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _TabBarDelegate(
                        TabBar(
                          controller: _tabs,
                          indicatorSize: TabBarIndicatorSize.tab,
                          labelStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          tabs: const [
                            Tab(text: '详情'),
                            Tab(text: '标签'),
                            Tab(text: '播放'),
                          ],
                        ),
                      ),
                    ),
                  ],
                  body: TabBarView(
                    controller: _tabs,
                    children: [
                      _infoTab(detail),
                      _tagsTab(detail),
                      _playTab(detail),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _topBar(BuildContext context, bool favorite) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back),
            color: Colors.white,
          ),
          const Spacer(),
          IconButton(
            tooltip: favorite ? '取消收藏' : '收藏',
            onPressed: () => ref
                .read(favoritesProvider.notifier)
                .toggle(widget.detail.toVideoModel()),
            icon: Icon(
              favorite ? Icons.favorite : Icons.favorite_border,
              color: favorite ? AppTheme.accent : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cover(BuildContext context, VideoDetail detail) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (detail.thumbnailUrl.isEmpty)
                const ColoredBox(
                  color: AppTheme.card,
                  child: Icon(Icons.movie, size: 48),
                )
              else
                CachedNetworkImage(
                  imageUrl: detail.thumbnailUrl,
                  fit: BoxFit.cover,
                ),
              ColoredBox(color: Colors.black26),
              if (detail.duration.isNotEmpty)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        detail.duration,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Center(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                  ),
                  onPressed: _openPlayer,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('播放'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titleBlock(VideoDetail detail) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            detail.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _meta(Icons.visibility, _formatCount(detail.views)),
              if (detail.duration.isNotEmpty)
                _meta(Icons.schedule, detail.duration),
              if (detail.likes > 0)
                _meta(Icons.thumb_up, _formatCount(detail.likes)),
              if (detail.uploadDate.isNotEmpty)
                _meta(Icons.event, detail.uploadDate),
              if (detail.ratingPercent > 0)
                _meta(
                  Icons.star,
                  '${detail.ratingPercent.toStringAsFixed(0)}%'
                      '（${detail.votes}）',
                ),
            ],
          ),
          if (detail.uploader.isNotEmpty || detail.models.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person, size: 16, color: AppTheme.accentSoft),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    detail.models.isNotEmpty
                        ? detail.models.join(' / ')
                        : detail.uploader,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                if (detail.qualitySummary.isNotEmpty)
                  Text(
                    detail.qualitySummary,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoTab(VideoDetail detail) {
    final hasDescription = detail.description.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        if (hasDescription) ...[
          Row(
            children: [
              const Text(
                '简介',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const Spacer(),
              if (detail.description.length > 120)
                TextButton(
                  onPressed: () =>
                      setState(() => _descriptionOpen = !_descriptionOpen),
                  child: Text(_descriptionOpen ? '收起' : '展开'),
                ),
            ],
          ),
          Text(
            detail.description,
            maxLines: _descriptionOpen ? null : 4,
            overflow: _descriptionOpen ? null : TextOverflow.ellipsis,
            style: const TextStyle(height: 1.5),
          ),
          const SizedBox(height: 16),
        ],
        _sectionCard(
          title: '上传信息',
          children: [
            _row('上传者', detail.uploader.isEmpty ? '未知' : detail.uploader),
            if (detail.models.isNotEmpty)
              _row('作者', detail.models.join(' / ')),
            _row('上传日期', detail.uploadDate.isEmpty ? '未知' : detail.uploadDate),
            _row('时长', detail.duration.isEmpty ? '未知' : detail.duration),
            if (detail.qualitySummary.isNotEmpty)
              _row('清晰度', detail.qualitySummary),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          '播放地址在打开播放页时从详情页实时解析，带时效令牌；过期后重新进入即可。',
          style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.5),
        ),
      ],
    );
  }

  Widget _tagsTab(VideoDetail detail) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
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
                  onPressed: () => _searchTag(tag),
                ),
            ],
          ),
        if (detail.models.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('作者', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final model in detail.models)
                ActionChip(
                  label: Text(model),
                  onPressed: () => _searchTag(model),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _playTab(VideoDetail detail) {
    if (detail.sources.isEmpty) {
      return const Center(
        child: Text('没有解析到播放地址', style: TextStyle(color: AppTheme.muted)),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        const Text(
          '清晰度',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 8),
        for (final source in detail.sources)
          Card(
            color: AppTheme.card,
            child: ListTile(
              leading: const Icon(Icons.high_quality),
              title: Text(source.label),
              subtitle: Text(
                source.url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppTheme.muted),
              ),
              trailing: const Icon(Icons.play_arrow),
              onTap: _openPlayer,
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _openPlayer,
          icon: const Icon(Icons.play_circle),
          label: const Text('进入播放器'),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppTheme.accentSoft),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: Colors.black,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar;
}

String _formatCount(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  return '$value';
}
