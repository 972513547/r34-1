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
    this.error,
    this.moreError,
  });

  final List<VideoModel> items;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final int page;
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

  Future<void> _loadFirstPage() async {
    _busy = true;
    state = const FeedState(loading: true);
    try {
      final page = await _api.fetchFeed(query, 1);
      if (!mounted) return;
      state = FeedState(items: page.items, hasMore: page.hasMore, page: 1);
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
      final page = await _api.fetchFeed(query, next);
      if (!mounted) return;
      state = FeedState(
        items: [...state.items, ...page.items],
        hasMore: page.hasMore,
        page: next,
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
}
