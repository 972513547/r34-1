/// A listing request: home sorts, keyword search or a single tag.
class FeedQuery {
  const FeedQuery._(this.kind, this.value);

  const FeedQuery.latest() : this._(FeedKind.latest, '');
  const FeedQuery.mostPopular() : this._(FeedKind.mostPopular, '');
  const FeedQuery.topRated() : this._(FeedKind.topRated, '');
  const FeedQuery.search(String query) : this._(FeedKind.search, query);
  const FeedQuery.tag(String tag) : this._(FeedKind.tag, tag);

  final FeedKind kind;
  final String value;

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
        return '/search/${encodeSearchTerm(value)}/$pagePart';
      case FeedKind.tag:
        return '/tags/${tagSlug(value)}/$pagePart';
    }
  }

  @override
  bool operator ==(Object other) =>
      other is FeedQuery && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);

  @override
  String toString() => 'FeedQuery(${kind.name}, "$value")';
}

enum FeedKind { latest, mostPopular, topRated, search, tag }

/// The site expects spaces as `+` inside the search path; `%20` is rejected.
String encodeSearchTerm(String raw) {
  final words = raw.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.map(Uri.encodeComponent).join('+');
}

String tagSlug(String raw) {
  return raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
