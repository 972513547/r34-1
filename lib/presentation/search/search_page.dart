import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/video_feed_view.dart';
import '../../data/models/feed_query.dart';
import '../../providers/video_providers.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  static const List<String> _suggestions = [
    'animation',
    '3d',
    'sfm',
    'overwatch',
    'genshin impact',
    'fortnite',
    'apex legends',
    'valorant',
  ];

  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(searchQueryProvider);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    ref.read(searchQueryProvider.notifier).state = value;
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(searchQueryProvider, (previous, next) {
      if (next.isNotEmpty && _controller.text != next) {
        _controller.text = next;
      }
    });

    final query = ref.watch(searchQueryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _submit,
            decoration: InputDecoration(
              hintText: '搜索关键词或标签',
              filled: true,
              fillColor: AppTheme.card,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => _submit(_controller.text),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in _suggestions)
                ActionChip(
                  label: Text(tag),
                  onPressed: () {
                    _controller.text = tag;
                    _submit(tag);
                  },
                ),
            ],
          ),
        ),
        Expanded(
          child: query.isEmpty
              ? const Center(
                  child: Text(
                    '输入关键词或点选热门标签',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                )
              : Consumer(
                  builder: (context, ref, child) {
                    final feedQuery = FeedQuery.search(query);
                    final state = ref.watch(feedProvider(feedQuery));
                    final notifier =
                        ref.read(feedProvider(feedQuery).notifier);
                    return VideoFeedView(
                      state: state,
                      onLoadMore: notifier.loadMore,
                      onRefresh: notifier.refresh,
                      onRetry: () => ref.invalidate(feedProvider(feedQuery)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
