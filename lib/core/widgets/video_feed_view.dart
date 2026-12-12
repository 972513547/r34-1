import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_providers.dart';
import '../../providers/video_providers.dart';
import '../theme/app_theme.dart';
import 'video_card.dart';

class VideoFeedView extends ConsumerStatefulWidget {
  const VideoFeedView({
    super.key,
    required this.state,
    required this.onLoadMore,
    required this.onRefresh,
    required this.onRetry,
    this.paged = false,
  });

  final FeedState state;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  /// Paged mode leaves scrolling alone and lets the screen drive the page.
  final bool paged;

  @override
  ConsumerState<VideoFeedView> createState() => _VideoFeedViewState();
}

class _VideoFeedViewState extends ConsumerState<VideoFeedView> {
  final _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant VideoFeedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new page replaces the whole grid, so staying at the old offset would
    // leave the reader in the middle of unrelated results.
    if (widget.paged && widget.state.page != oldWidget.state.page) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final paged = widget.paged;
    final columns = ref.watch(appSettingsProvider).columns;
    if (state.loading && state.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: widget.onRetry, child: const Text('重试')),
            ],
          ),
        ),
      );
    }
    if (state.isEmpty) {
      return const Center(
        child: Text('没有内容', style: TextStyle(color: AppTheme.muted)),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (paged) return false;
          if (notification.metrics.extentAfter < 600 && state.moreError == null) {
            widget.onLoadMore();
          }
          return false;
        },
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: columns == 2 ? 0.78 : 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => VideoCard(video: state.items[index]),
                  childCount: state.items.length,
                ),
              ),
            ),
            SliverToBoxAdapter(child: _footer(state)),
          ],
        ),
      ),
    );
  }

  Widget _footer(FeedState state) {
    if (widget.paged) return const SizedBox(height: 12);
    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (state.moreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton(
            onPressed: widget.onLoadMore,
            child: Text('${state.moreError} · 点按重试'),
          ),
        ),
      );
    }
    if (!state.hasMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: Text(
            '已到最后一页',
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ),
      );
    }
    return const SizedBox(height: 24);
  }
}
