import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/feed_query.dart';
import '../data/models/video_detail.dart';
import '../data/models/video_model.dart';
import '../data/sources/r34_api.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main()');
});

final r34ApiProvider = Provider<R34Api>((ref) => R34Api());

final ageConfirmedProvider =
    StateNotifierProvider<AgeConfirmedNotifier, bool>((ref) {
  return AgeConfirmedNotifier(ref.watch(sharedPreferencesProvider));
});

class AgeConfirmedNotifier extends StateNotifier<bool> {
  AgeConfirmedNotifier(this._prefs) : super(_prefs.getBool(_key) ?? false);

  static const _key = 'age_confirmed_18';
  final SharedPreferences _prefs;

  Future<void> confirm() async {
    state = true;
    await _prefs.setBool(_key, true);
  }

  Future<void> reset() async {
    state = false;
    await _prefs.setBool(_key, false);
  }
}

final searchQueryProvider = StateProvider<String>((ref) => '');

/// Everything the search page filters on: ids for the site, names for the
/// client-side exclude pass.
final searchFiltersProvider = StateProvider<SearchFilters>(
  (ref) => const SearchFilters(),
);

final homeQueryProvider =
    StateProvider<FeedQuery>((ref) => const FeedQuery.latest());

final feedProvider = StateNotifierProvider.autoDispose
    .family<FeedNotifier, FeedState, FeedQuery>((ref, query) {
  return FeedNotifier(ref.watch(r34ApiProvider), query);
});

final detailProvider =
    FutureProvider.autoDispose.family<VideoDetail, String>((ref, pageUrl) {
  return ref.watch(r34ApiProvider).fetchDetail(pageUrl);
});

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, List<VideoModel>>((ref) {
  return FavoritesNotifier(ref.watch(sharedPreferencesProvider));
});

class FavoritesNotifier extends StateNotifier<List<VideoModel>> {
  FavoritesNotifier(this._prefs) : super(_load(_prefs));

  static const _key = 'favorites_json';
  final SharedPreferences _prefs;

  static List<VideoModel> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const <VideoModel>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => VideoModel.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const <VideoModel>[];
    }
  }

  bool contains(String id) => state.any((v) => v.id == id);

  Future<void> clear() async {
    state = const <VideoModel>[];
    await _prefs.remove(_key);
  }

  Future<void> toggle(VideoModel video) async {
    if (contains(video.id)) {
      state = state.where((v) => v.id != video.id).toList();
    } else {
      state = [video, ...state];
    }
    await _prefs.setString(
      _key,
      jsonEncode(state.map((e) => e.toJson()).toList()),
    );
  }
}

class FeedState {
  const FeedState({
    this.items = const <VideoModel>[],
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.page = 0,
    this.totalPages = 0,
    this.total = 0,
    this.error,
    this.moreError,
  });

  final List<VideoModel> items;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final int page;

  /// 0 while unknown; the pager falls back to [hasMore] in that case.
  final int totalPages;
  final int total;
  final String? error;
  final String? moreError;

  bool get isEmpty => items.isEmpty;
}

/// Loads page by page from the live site; no fallback catalogue.
class FeedNotifier extends StateNotifier<FeedState> {
  FeedNotifier(this._api, this.query) : super(const FeedState(loading: true)) {
    _loadFirstPage();
  }

  final R34Api _api;
  final FeedQuery query;
  bool _busy = false;

  /// How many empty pages in a row are tolerated before giving up, so a heavy
  /// exclude list cannot spin the pagination forever.
  static const int _maxEmptyPages = 5;

  Future<void> _loadFirstPage() async {
    _busy = true;
    state = const FeedState(loading: true);
    try {
      final page = await _fetchFrom(1);
      if (!mounted) return;
      state = FeedState(
        items: page.items,
        hasMore: page.hasMore,
        page: page.lastPage,
        total: page.total,
        totalPages: page.totalPages,
      );
    } on R34ApiException catch (error) {
      if (!mounted) return;
      state = FeedState(error: error.message);
    } catch (error) {
      if (!mounted) return;
      state = FeedState(error: '加载失败：$error');
    } finally {
      _busy = false;
    }
  }

  /// Pulls pages until something survives the exclude filter or the list ends.
  Future<_LoadedPage> _fetchFrom(int startPage) async {
    var page = startPage;
    var hasMore = true;
    var empty = 0;
    var total = 0;
    var totalPages = 0;
    while (hasMore && empty < _maxEmptyPages) {
      final result = await _api.fetchFeed(query, page);
      hasMore = result.hasMore;
      if (result.total > 0) total = result.total;
      totalPages = total > 0 ? (total / R34Api.pageSize).ceil() : 0;
      final kept = await _dropExcluded(result.items);
      if (kept.isNotEmpty) {
        return _LoadedPage(
          items: kept,
          hasMore: hasMore,
          lastPage: page,
          total: total,
          totalPages: totalPages,
        );
      }
      if (!hasMore) {
        return _LoadedPage(
          items: const <VideoModel>[],
          hasMore: false,
          lastPage: page,
          total: total,
          totalPages: totalPages,
        );
      }
      page++;
      empty++;
    }
    return _LoadedPage(
      items: const <VideoModel>[],
      hasMore: false,
      lastPage: page,
      total: total,
      totalPages: totalPages,
    );
  }

  Future<List<VideoModel>> _dropExcluded(List<VideoModel> items) async {
    if (!query.hasExcludes) return items;
    final excludedTags = query.excludeTags.map(tagSlug).toSet();
    final excludedCategories = query.excludeCategories.map(tagSlug).toSet();
    final needsTags = excludedTags.isNotEmpty;
    final needsCategories = excludedCategories.isNotEmpty;
    const batch = 4;
    final kept = <VideoModel>[];
    for (var i = 0; i < items.length; i += batch) {
      final slice = items.skip(i).take(batch).toList();
      final lookups = await Future.wait(
        slice.map((item) async {
          try {
            return await _api.fetchVideoFacets(item.detailUrl);
          } catch (_) {
            return null;
          }
        }),
      );
      for (var j = 0; j < slice.length; j++) {
        final facets = lookups[j];
        // A failed lookup keeps the card: hiding it would be a silent data loss.
        if (facets == null) {
          kept.add(slice[j]);
          continue;
        }
        if (needsTags && facets.tags.intersection(excludedTags).isNotEmpty) {
          continue;
        }
        if (needsCategories &&
            facets.categories.intersection(excludedCategories).isNotEmpty) {
          continue;
        }
        kept.add(slice[j]);
      }
    }
    return kept;
  }

  Future<void> refresh() => _loadFirstPage();

  Future<void> loadMore() async {
    if (_busy || !state.hasMore || state.items.isEmpty) return;
    _busy = true;
    state = FeedState(
      items: state.items,
      hasMore: state.hasMore,
      page: state.page,
      loadingMore: true,
    );
    try {
      final next = state.page + 1;
      final page = await _fetchFrom(next);
      if (!mounted) return;
      final seen = state.items.map((e) => e.id).toSet();
      final appended = page.items.where((e) => seen.add(e.id)).toList();
      state = FeedState(
        items: [...state.items, ...appended],
        hasMore: page.hasMore,
        page: page.lastPage,
        total: page.total,
        totalPages: page.totalPages,
      );
    } on R34ApiException catch (error) {
      if (!mounted) return;
      state = FeedState(
        items: state.items,
        hasMore: state.hasMore,
        page: state.page,
        moreError: error.message,
      );
    } catch (error) {
      if (!mounted) return;
      state = FeedState(
        items: state.items,
        hasMore: state.hasMore,
        page: state.page,
        moreError: '加载更多失败：$error',
      );
    } finally {
      _busy = false;
    }
  }

  /// Replaces the list with [page], used by the pager on the search screen.
  Future<void> goToPage(int page) async {
    if (_busy || page < 1 || page == state.page) return;
    _busy = true;
    try {
      final result = await _fetchFrom(page);
      if (!mounted) return;
      state = FeedState(
        items: result.items,
        hasMore: result.hasMore,
        page: result.lastPage,
        total: result.total,
        totalPages: result.totalPages,
      );
    } on R34ApiException catch (error) {
      if (!mounted) return;
      state = FeedState(error: error.message);
    } catch (error) {
      if (!mounted) return;
      state = FeedState(error: '加载失败：$error');
    } finally {
      _busy = false;
    }
  }
}

class _LoadedPage {
  const _LoadedPage({
    required this.items,
    required this.hasMore,
    required this.lastPage,
    required this.total,
    required this.totalPages,
  });

  final List<VideoModel> items;
  final bool hasMore;
  final int lastPage;
  final int total;
  final int totalPages;
}
