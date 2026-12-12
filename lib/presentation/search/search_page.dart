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

  Future<void> _openTagSheet() async {
    final result = await showModalBottomSheet<_TagSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _TagFilterSheet(
          include: ref.read(searchIncludeTagsProvider),
          exclude: ref.read(searchExcludeTagsProvider),
          suggestions: _suggestions,
        ),
      ),
    );
    if (result == null || !mounted) return;
    ref.read(searchIncludeTagsProvider.notifier).state = result.include;
    ref.read(searchExcludeTagsProvider.notifier).state = result.exclude;
  }

  void _removeInclude(String tag) {
    final next = ref
        .read(searchIncludeTagsProvider)
        .where((t) => t != tag)
        .toList();
    ref.read(searchIncludeTagsProvider.notifier).state = next;
  }

  void _removeExclude(String tag) {
    final next = ref
        .read(searchExcludeTagsProvider)
        .where((t) => t != tag)
        .toList();
    ref.read(searchExcludeTagsProvider.notifier).state = next;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(searchQueryProvider, (previous, next) {
      if (next.isNotEmpty && _controller.text != next) {
        _controller.text = next;
      }
    });

    final keyword = ref.watch(searchQueryProvider);
    final include = ref.watch(searchIncludeTagsProvider);
    final exclude = ref.watch(searchExcludeTagsProvider);

    final terms = [keyword, ...include]
        .where((e) => e.trim().isNotEmpty)
        .join(' ');
    final hasQuery = terms.isNotEmpty;
    final activeCount = include.length + exclude.length;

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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _openTagSheet,
                icon: const Icon(Icons.filter_alt_outlined, size: 18),
                label: Text(
                  activeCount == 0 ? '标签筛选' : '标签筛选（$activeCount）',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final tag in include)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InputChip(
                            label: Text('+ $tag'),
                            onDeleted: () => _removeInclude(tag),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      for (final tag in exclude)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InputChip(
                            label: Text('- $tag'),
                            onDeleted: () => _removeExclude(tag),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (activeCount == 0)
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
          child: !hasQuery
              ? const Center(
                  child: Text(
                    '输入关键词或点选热门标签',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                )
              : Consumer(
                  builder: (context, ref, child) {
                    final feedQuery = FeedQuery.search(
                      terms,
                      excludeTags: exclude,
                    );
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

class _TagSelection {
  const _TagSelection(this.include, this.exclude);

  final List<String> include;
  final List<String> exclude;
}

class _TagFilterSheet extends StatefulWidget {
  const _TagFilterSheet({
    required this.include,
    required this.exclude,
    required this.suggestions,
  });

  final List<String> include;
  final List<String> exclude;
  final List<String> suggestions;

  @override
  State<_TagFilterSheet> createState() => _TagFilterSheetState();
}

class _TagFilterSheetState extends State<_TagFilterSheet> {
  late final List<String> _include = [...widget.include];
  late final List<String> _exclude = [...widget.exclude];

  final _includeController = TextEditingController();
  final _excludeController = TextEditingController();

  @override
  void dispose() {
    _includeController.dispose();
    _excludeController.dispose();
    super.dispose();
  }

  void _add(List<String> target, String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    setState(() {
      if (target.any((t) => tagSlug(t) == tagSlug(value))) return;
      target.add(value);
    });
  }

  Widget _section({
    required String title,
    required String hint,
    required List<String> tags,
    required TextEditingController controller,
    required void Function(String) onAdd,
    required List<String> suggestions,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(hint, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (value) {
                  onAdd(value);
                  controller.clear();
                },
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: '输入标签后回车添加',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                onAdd(controller.text);
                controller.clear();
              },
              child: const Text('添加'),
            ),
          ],
        ),
        if (tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in tags)
                  InputChip(
                    label: Text(tag),
                    onDeleted: () => setState(() => tags.remove(tag)),
                  ),
              ],
            ),
          ),
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in suggestions)
                  ActionChip(
                    label: Text(tag),
                    onPressed: () => onAdd(tag),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '标签筛选',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _section(
              title: '包含标签',
              hint: '并进搜索词，站点按 AND 匹配',
              tags: _include,
              controller: _includeController,
              onAdd: (value) => _add(_include, value),
              suggestions: widget.suggestions,
            ),
            const SizedBox(height: 20),
            _section(
              title: '排除标签',
              hint: '逐条读取标签后剔除，加载会慢一些',
              tags: _exclude,
              controller: _excludeController,
              onAdd: (value) => _add(_exclude, value),
              suggestions: const <String>[],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(
                      _TagSelection(_include, _exclude),
                    ),
                    child: const Text('应用'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
