import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/video_feed_view.dart';
import '../../data/models/feed_query.dart';
import '../../providers/settings_providers.dart';
import '../../providers/video_providers.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = ref.read(searchFiltersProvider).keyword;
    final preferred = ref.read(appSettingsProvider).defaultSort;
    if (preferred != SearchSort.newest) {
      final filters = ref.read(searchFiltersProvider);
      ref.read(searchFiltersProvider.notifier).state =
          filters.copyWith(sort: preferred);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final filters = ref.read(searchFiltersProvider);
    ref.read(searchFiltersProvider.notifier).state =
        filters.copyWith(keyword: raw.trim());
    FocusScope.of(context).unfocus();
  }

  Future<void> _openFilters() async {
    final current = ref.read(searchFiltersProvider);
    final next = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _FilterSheet(initial: current),
      ),
    );
    if (next == null || !mounted) return;
    ref.read(searchFiltersProvider.notifier).state = next;
    _controller.text = next.keyword;
  }

  void _clearAll() {
    ref.read(searchFiltersProvider.notifier).state = const SearchFilters();
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(searchFiltersProvider);

    ref.listen<SearchFilters>(searchFiltersProvider, (previous, next) {
      if (next.keyword.isNotEmpty && _controller.text != next.keyword) {
        _controller.text = next.keyword;
      }
    });

    final hasQuery = !filters.isEmpty;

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
              hintText: '搜索关键词，可再按标签筛选',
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
                onPressed: _openFilters,
                icon: const Icon(Icons.tune, size: 18),
                label: Text(
                  filters.activeCount == 0
                      ? '筛选'
                      : '筛选（${filters.activeCount}）',
                ),
              ),
              if (filters.activeCount > 0) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _clearAll,
                  child: const Text('清空'),
                ),
              ],
              const Spacer(),
              PopupMenuButton<SearchSort>(
                tooltip: '排序',
                initialValue: filters.sort,
                onSelected: (sort) => ref
                    .read(searchFiltersProvider.notifier)
                    .state = filters.copyWith(sort: sort),
                itemBuilder: (context) => [
                  for (final sort in SearchSort.values)
                    PopupMenuItem<SearchSort>(
                      value: sort,
                      child: Text(sort.label),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sort, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        filters.sort.label,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (filters.activeCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final term in filters.tags)
                  _ActiveChip(
                    label: '+ ${term.title}',
                    onDeleted: () {
                      final next = filters.copyWith(
                        tags: filters.tags.where((t) => t.id != term.id).toList(),
                      );
                      ref.read(searchFiltersProvider.notifier).state = next;
                    },
                  ),
                for (final term in filters.categories)
                  _ActiveChip(
                    label: '+ ${term.title}',
                    onDeleted: () {
                      final next = filters.copyWith(
                        categories: filters.categories
                            .where((t) => t.id != term.id)
                            .toList(),
                      );
                      ref.read(searchFiltersProvider.notifier).state = next;
                    },
                  ),
                for (final term in filters.models)
                  _ActiveChip(
                    label: '+ ${term.title}',
                    onDeleted: () {
                      final next = filters.copyWith(
                        models:
                            filters.models.where((t) => t.id != term.id).toList(),
                      );
                      ref.read(searchFiltersProvider.notifier).state = next;
                    },
                  ),
                for (final term in filters.excludedTags)
                  _ActiveChip(
                    label: '- ${term.title}',
                    onDeleted: () {
                      final next = filters.copyWith(
                        excludedTags: filters.excludedTags
                            .where((t) => t.id != term.id)
                            .toList(),
                      );
                      ref.read(searchFiltersProvider.notifier).state = next;
                    },
                  ),
                for (final term in filters.excludedCategories)
                  _ActiveChip(
                    label: '- ${term.title}',
                    onDeleted: () {
                      final next = filters.copyWith(
                        excludedCategories: filters.excludedCategories
                            .where((t) => t.id != term.id)
                            .toList(),
                      );
                      ref.read(searchFiltersProvider.notifier).state = next;
                    },
                  ),
              ],
            ),
          ),
        Expanded(
          child: !hasQuery
              ? const Center(
                  child: Text(
                    '输入关键词，或用筛选选择标签、分类、作者',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.muted),
                  ),
                )
              : Consumer(
                  builder: (context, ref, child) {
                    final feedQuery = filters.toQuery();
                    final state = ref.watch(feedProvider(feedQuery));
                    final notifier =
                        ref.read(feedProvider(feedQuery).notifier);
                    return Column(
                      children: [
                        Expanded(
                          child: VideoFeedView(
                            state: state,
                            paged: true,
                            onLoadMore: notifier.loadMore,
                            onRefresh: notifier.refresh,
                            onRetry: () =>
                                ref.invalidate(feedProvider(feedQuery)),
                          ),
                        ),
                        _Pager(
                          page: state.page,
                          totalPages: state.totalPages,
                          total: state.total,
                          loading: state.loading,
                          onGo: notifier.goToPage,
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
    required this.page,
    required this.totalPages,
    required this.total,
    required this.loading,
    required this.onGo,
  });

  final int page;
  final int totalPages;
  final int total;
  final bool loading;
  final Future<void> Function(int page) onGo;

  Future<void> _jump(BuildContext context) async {
    final controller = TextEditingController(text: '$page');
    final target = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('跳到哪一页'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '1 - ${totalPages == 0 ? '?' : totalPages}',
          ),
          onSubmitted: (value) =>
              Navigator.of(context).pop(int.tryParse(value.trim())),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(int.tryParse(controller.text.trim())),
            child: const Text('跳转'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (target == null) return;
    final upper = totalPages == 0 ? target : totalPages;
    final clamped = target.clamp(1, upper < 1 ? 1 : upper);
    await onGo(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final hasPrev = page > 1;
    final hasNext = totalPages == 0 ? true : page < totalPages;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            IconButton(
              tooltip: '上一页',
              onPressed: hasPrev && !loading ? () => onGo(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton(
                onPressed: totalPages == 0 ? null : () => _jump(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      totalPages == 0
                          ? '第 $page 页'
                          : '第 $page / $totalPages 页',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (total > 0)
                      Text(
                        '共 $total 个结果',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: '下一页',
              onPressed: hasNext && !loading ? () => onGo(page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(label),
      onDeleted: onDeleted,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final SearchFilters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SearchFilters _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Text(
                    '筛选',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(_draft),
                    child: const Text('应用'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _FilterColumns(
                draft: _draft,
                onChanged: (next) => setState(() => _draft = next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Three columns, matching the site's own filter drawer: tags, categories,
/// artists. Tags can be marked for exclusion with the minus toggle.
class _FilterColumns extends StatelessWidget {
  const _FilterColumns({required this.draft, required this.onChanged});

  final SearchFilters draft;
  final ValueChanged<SearchFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _FilterColumn(
            title: '标签',
            kind: FilterTermKind.tag,
            selected: draft.tags,
            excluded: draft.excludedTags,
            onChanged: (selected, excluded) => onChanged(
              draft.copyWith(tags: selected, excludedTags: excluded),
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: _FilterColumn(
            title: '分类',
            kind: FilterTermKind.category,
            selected: draft.categories,
            excluded: draft.excludedCategories,
            onChanged: (selected, excluded) => onChanged(
              draft.copyWith(
                categories: selected,
                excludedCategories: excluded,
              ),
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: _FilterColumn(
            title: '作者',
            kind: FilterTermKind.model,
            selected: draft.models,
            onChanged: (selected, _) =>
                onChanged(draft.copyWith(models: selected)),
          ),
        ),
      ],
    );
  }
}

class _FilterColumn extends ConsumerStatefulWidget {
  const _FilterColumn({
    required this.title,
    required this.kind,
    required this.selected,
    required this.onChanged,
    this.excluded,
  });

  final String title;
  final FilterTermKind kind;
  final List<FilterTerm> selected;
  final List<FilterTerm>? excluded;
  final void Function(List<FilterTerm> selected, List<FilterTerm> excluded)
      onChanged;

  @override
  ConsumerState<_FilterColumn> createState() => _FilterColumnState();
}

class _FilterColumnState extends ConsumerState<_FilterColumn> {
  final _controller = TextEditingController();
  List<FilterTerm> _results = const <FilterTerm>[];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String raw) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final terms = await ref
          .read(r34ApiProvider)
          .searchFilterTerms(widget.kind, raw);
      if (!mounted) return;
      setState(() {
        _results = terms;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  bool _isSelected(FilterTerm term) =>
      widget.selected.any((t) => t.id == term.id);

  bool _isExcluded(FilterTerm term) =>
      (widget.excluded ?? const <FilterTerm>[]).any((t) => t.id == term.id);

  void _add(FilterTerm term) {
    if (_isSelected(term) || _isExcluded(term)) return;
    widget.onChanged([...widget.selected, term], widget.excluded ?? const []);
  }

  void _remove(FilterTerm term) {
    widget.onChanged(
      widget.selected.where((t) => t.id != term.id).toList(),
      widget.excluded ?? const [],
    );
  }

  void _toggleExclude(FilterTerm term) {
    final excluded = widget.excluded ?? const <FilterTerm>[];
    final isExcluded = excluded.any((t) => t.id == term.id);
    if (isExcluded) {
      widget.onChanged(
        widget.selected,
        excluded.where((t) => t.id != term.id).toList(),
      );
      return;
    }
    widget.onChanged(
      widget.selected.where((t) => t.id != term.id).toList(),
      [...excluded, term],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (widget.kind == FilterTermKind.tag)
                const Text(
                  '− 表示排除',
                  style: TextStyle(fontSize: 10, color: AppTheme.muted),
                )
              else if (widget.kind == FilterTermKind.category)
                const Text(
                  '− 表示排除',
                  style: TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextField(
            controller: _controller,
            style: const TextStyle(fontSize: 13),
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            onChanged: (value) {
              if (value.trim().isEmpty) _search('');
            },
            decoration: const InputDecoration(
              isDense: true,
              hintText: '搜索',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 11, color: Colors.redAccent),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final term = _results[index];
              final selected = _isSelected(term);
              final excluded = _isExcluded(term);
              return InkWell(
                onTap: selected || excluded ? null : () => _add(term),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              term.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? AppTheme.accent
                                    : excluded
                                        ? Colors.redAccent
                                        : null,
                              ),
                            ),
                            if (term.total > 0)
                              Text(
                                '${term.total}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.kind != FilterTermKind.model)
                        InkWell(
                          onTap: () => _toggleExclude(term),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              excluded
                                  ? Icons.remove_circle
                                  : Icons.remove_circle_outline,
                              size: 18,
                              color: excluded
                                  ? Colors.redAccent
                                  : AppTheme.muted,
                            ),
                          ),
                        ),
                      if (selected)
                        IconButton(
                          onPressed: () => _remove(term),
                          icon: const Icon(Icons.close, size: 16),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
