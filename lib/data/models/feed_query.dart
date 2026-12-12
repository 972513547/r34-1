/// A listing request: home sorts, keyword search, or filtered search.
class FeedQuery {
  const FeedQuery._(
    this.kind,
    this.value, {
    this.tagIds = const <String>[],
    this.categoryIds = const <String>[],
    this.modelIds = const <String>[],
    this.excludeTags = const <String>[],
    this.excludeCategories = const <String>[],
    this.sort = SearchSort.newest,
  });

  const FeedQuery.latest() : this._(FeedKind.latest, '');
  const FeedQuery.mostPopular() : this._(FeedKind.mostPopular, '');
  const FeedQuery.topRated() : this._(FeedKind.topRated, '');

  /// [value] is the free-text query; tag/category/artist ids come from the
  /// site's own json endpoints and are what really narrow the result set.
  const FeedQuery.search(
    String value, {
    List<String> tagIds = const <String>[],
    List<String> categoryIds = const <String>[],
    List<String> modelIds = const <String>[],
    List<String> excludeTags = const <String>[],
    List<String> excludeCategories = const <String>[],
    SearchSort sort = SearchSort.newest,
  }) : this._(
          FeedKind.search,
          value,
          tagIds: tagIds,
          categoryIds: categoryIds,
          modelIds: modelIds,
          excludeTags: excludeTags,
          excludeCategories: excludeCategories,
          sort: sort,
        );

  const FeedQuery.tag(String tag) : this._(FeedKind.tag, tag);

  final FeedKind kind;
  final String value;
  final List<String> tagIds;
  final List<String> categoryIds;
  final List<String> modelIds;

  /// Tag names dropped on the client: the site ignores every exclude parameter
  /// this client can reach, so the filter runs after each page loads.
  final List<String> excludeTags;

  /// Category slugs dropped the same way, from the same popup fragment.
  final List<String> excludeCategories;

  /// Server-side ordering; ignored by the home feeds, which have their own kind.
  final SearchSort sort;

  bool get hasExcludes =>
      excludeTags.isNotEmpty || excludeCategories.isNotEmpty;

  bool get hasFilters =>
      tagIds.isNotEmpty ||
      categoryIds.isNotEmpty ||
      modelIds.isNotEmpty ||
      hasExcludes;

  String get label {
    switch (kind) {
      case FeedKind.latest:
        return '最新';
      case FeedKind.mostPopular:
        return '最多观看';
      case FeedKind.topRated:
        return '最高评分';
      case FeedKind.search:
        return '搜索「$value」';
      case FeedKind.tag:
        return '标签「$value」';
    }
  }

  /// Path for [page]; page 1 is the bare listing path.
  String pathForPage(int page) {
    final pagePart = page <= 1 ? '' : '$page/';
    switch (kind) {
      case FeedKind.latest:
        return '/latest-updates/$pagePart';
      case FeedKind.mostPopular:
        return '/most-popular/$pagePart';
      case FeedKind.topRated:
        return '/top-rated/$pagePart';
      case FeedKind.search:
        return _searchPath(page);
      case FeedKind.tag:
        return '/tags/${tagSlug(value)}/$pagePart';
    }
  }

  /// Paging shape depends on whether there is a keyword.
  ///
  /// * keyword -> `/search/<words>/<page>/?q=`, the empty `q=` is what keeps the
  ///   path page from 404ing; the keyword already lives in the path.
  /// * filters only -> `/search/?tag_ids=...&from_videos=<offset>`, because the
  ///   path page is ignored once there is no keyword.
  /// Mixing a keyword with `from_videos` 404s, so never combine them.
  String _searchPath(int page) {
    final words = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final filters = <String>[
      if (tagIds.isNotEmpty) 'tag_ids=all,${tagIds.join(',')}',
      if (categoryIds.isNotEmpty) 'category_ids=all,${categoryIds.join(',')}',
      if (modelIds.isNotEmpty) 'model_ids=${modelIds.join(',')}',
    ];

    if (words.isEmpty) {
      final params = <String>[
        ...filters,
        if (page > 1) 'from_videos=${(page - 1) * 24}',
        if (sort != SearchSort.newest) 'sort_by=${sort.param}',
      ];
      if (params.isEmpty) return '/search/';
      return '/search/?${params.join('&')}';
    }

    final keywordPath = '${words.map(Uri.encodeComponent).join('+')}/';
    final pagePart = page <= 1 ? '' : '$page/';
    final params = <String>[
      ...filters,
      'q=',
      if (sort != SearchSort.newest) 'sort_by=${sort.param}',
    ];
    return '/search/$keywordPath$pagePart?${params.join('&')}';
  }

  @override
  bool operator ==(Object other) {
    if (other is! FeedQuery || other.kind != kind || other.value != value) {
      return false;
    }
    return _sameList(other.tagIds, tagIds) &&
        _sameList(other.categoryIds, categoryIds) &&
        _sameList(other.modelIds, modelIds) &&
        _sameList(other.excludeTags, excludeTags) &&
        _sameList(other.excludeCategories, excludeCategories) &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
        kind,
        value,
        Object.hashAll(tagIds),
        Object.hashAll(categoryIds),
        Object.hashAll(modelIds),
        Object.hashAll(excludeTags),
        Object.hashAll(excludeCategories),
        sort,
      );

  @override
  String toString() => 'FeedQuery(${kind.name}, "$value", '
      'tags: $tagIds, cats: $categoryIds, models: $modelIds, '
      'exclude: $excludeTags, excludeCats: $excludeCategories, '
      'sort: ${sort.name})';

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

enum FeedKind { latest, mostPopular, topRated, search, tag }

/// What the site's own sort links offer; there is no favourites ordering.
enum SearchSort {
  newest('post_date', '最新'),
  mostViewed('video_viewed', '播放量'),
  topRated('rating', '评分'),
  longest('duration', '时长'),
  random('pseudo_rand', '随机');

  const SearchSort(this.param, this.label);

  final String param;
  final String label;
}

/// Lowercase slug, the form tag ids resolve to on the site.
String tagSlug(String raw) {
  return raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

/// A tag / category / artist as the site's json endpoints describe it.
class FilterTerm {
  const FilterTerm({
    required this.id,
    required this.title,
    this.total = 0,
  });

  final String id;
  final String title;
  final int total;

  FeedQuery applyTo(FeedQuery query, FilterTermKind kind) {
    switch (kind) {
      case FilterTermKind.tag:
        return FeedQuery.search(
          query.value,
          tagIds: [...query.tagIds, id],
          categoryIds: query.categoryIds,
          modelIds: query.modelIds,
          excludeTags: query.excludeTags,
        );
      case FilterTermKind.category:
        return FeedQuery.search(
          query.value,
          tagIds: query.tagIds,
          categoryIds: [...query.categoryIds, id],
          modelIds: query.modelIds,
          excludeTags: query.excludeTags,
        );
      case FilterTermKind.model:
        return FeedQuery.search(
          query.value,
          tagIds: query.tagIds,
          categoryIds: query.categoryIds,
          modelIds: [...query.modelIds, id],
          excludeTags: query.excludeTags,
        );
    }
  }
}

enum FilterTermKind { tag, category, model }

/// The search page's filter state: three include columns plus tag exclusion.
class SearchFilters {
  const SearchFilters({
    this.keyword = '',
    this.tags = const <FilterTerm>[],
    this.categories = const <FilterTerm>[],
    this.models = const <FilterTerm>[],
    this.excludedTags = const <FilterTerm>[],
    this.excludedCategories = const <FilterTerm>[],
    this.sort = SearchSort.newest,
  });

  final String keyword;
  final List<FilterTerm> tags;
  final List<FilterTerm> categories;
  final List<FilterTerm> models;
  final List<FilterTerm> excludedTags;
  final List<FilterTerm> excludedCategories;
  final SearchSort sort;

  int get activeCount =>
      tags.length +
      categories.length +
      models.length +
      excludedTags.length +
      excludedCategories.length;

  bool get isEmpty =>
      keyword.trim().isEmpty &&
      tags.isEmpty &&
      categories.isEmpty &&
      models.isEmpty &&
      excludedTags.isEmpty &&
      excludedCategories.isEmpty;

  SearchFilters copyWith({
    String? keyword,
    List<FilterTerm>? tags,
    List<FilterTerm>? categories,
    List<FilterTerm>? models,
    List<FilterTerm>? excludedTags,
    List<FilterTerm>? excludedCategories,
    SearchSort? sort,
  }) {
    return SearchFilters(
      keyword: keyword ?? this.keyword,
      tags: tags ?? this.tags,
      categories: categories ?? this.categories,
      models: models ?? this.models,
      excludedTags: excludedTags ?? this.excludedTags,
      excludedCategories: excludedCategories ?? this.excludedCategories,
      sort: sort ?? this.sort,
    );
  }

  FeedQuery toQuery() {
    return FeedQuery.search(
      keyword,
      tagIds: tags.map((t) => t.id).toList(),
      categoryIds: categories.map((t) => t.id).toList(),
      modelIds: models.map((t) => t.id).toList(),
      excludeTags: excludedTags.map((t) => t.title).toList(),
      excludeCategories: excludedCategories.map((t) => t.title).toList(),
      sort: sort,
    );
  }
}
