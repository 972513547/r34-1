import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/video_feed_view.dart';
import '../../data/models/feed_query.dart';
import '../../providers/video_providers.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const List<FeedQuery> _queries = [
    FeedQuery.latest(),
    FeedQuery.mostPopular(),
    FeedQuery.topRated(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(homeQueryProvider);
    final state = ref.watch(feedProvider(query));
    final notifier = ref.read(feedProvider(query).notifier);

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: _queries.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final option = _queries[index];
              return ChoiceChip(
                label: Text(option.label),
                selected: option == query,
                onSelected: (_) =>
                    ref.read(homeQueryProvider.notifier).state = option,
              );
            },
          ),
        ),
        Expanded(
          child: VideoFeedView(
            state: state,
            onLoadMore: notifier.loadMore,
            onRefresh: notifier.refresh,
            onRetry: () => ref.invalidate(feedProvider(query)),
          ),
        ),
      ],
    );
  }
}
