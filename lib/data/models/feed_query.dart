/// A listing request: home sorts, keyword search or a single tag.
class FeedQuery {
  const FeedQuery._(this.kind, this.value, this.excludeTags);

  const FeedQuery.latest() : this._(FeedKind.latest, '', const <String>[]);
  const FeedQuery.mostPopular()
      : this._(FeedKind.mostPopular, '', const <String>[]);
  const FeedQuery.topRated()
      : this._(FeedKind.topRated, '', const <String>[]);

  /// [query] already carries the tags to include: the site matches every word,
  /// so `tag a tag b` is the only server-side AND it offers.
  const FeedQuery.search(String query, {List<String> excludeTags = const <String>[]})
      : this._(FeedKind.search, query, excludeTags);

  const FeedQuery.tag(String tag) : this._(FeedKind.tag, tag, const <String>[]);

  final FeedKind kind;
  final String value;

  /// Tags dropped on the client: the site ignores every exclude-style parameter.
  final List<String> excludeTags;

  bool get hasExcludes => excludeTags.isNotEmpty;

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
  bool operator ==(Object other) {
    if (other is! FeedQuery || other.kind != kind || other.value != value) {
      return false;
    }
    if (other.excludeTags.length != excludeTags.length) return false;
    for (var i = 0; i < excludeTags.length; i++) {
      if (other.excludeTags[i] != excludeTags[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(kind, value, Object.hashAll(excludeTags));

  @override
  String toString() =>
      'FeedQuery(${kind.name}, "$value", exclude: $excludeTags)';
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
