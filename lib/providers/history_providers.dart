import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/history_entry.dart';
import '../data/models/video_model.dart';
import 'video_providers.dart';

final historyProvider =
    StateNotifierProvider<HistoryNotifier, List<HistoryEntry>>((ref) {
  return HistoryNotifier(ref.watch(sharedPreferencesProvider));
});

/// Newest first, one entry per video, capped so the JSON stays small.
class HistoryNotifier extends StateNotifier<List<HistoryEntry>> {
  HistoryNotifier(this._prefs) : super(_load(_prefs));

  static const _key = 'history_json';
  static const int _maxEntries = 200;

  final SharedPreferences _prefs;

  static List<HistoryEntry> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const <HistoryEntry>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => HistoryEntry.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const <HistoryEntry>[];
    }
  }

  Future<void> record(VideoModel video) async {
    final entry = HistoryEntry(video: video, viewedAt: DateTime.now());
    final next = [
      entry,
      ...state.where((e) => e.video.id != video.id),
    ];
    state = next.length > _maxEntries ? next.sublist(0, _maxEntries) : next;
    await _persist();
  }

  Future<void> remove(String videoId) async {
    state = state.where((e) => e.video.id != videoId).toList();
    await _persist();
  }

  Future<void> clear() async {
    state = const <HistoryEntry>[];
    await _prefs.remove(_key);
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _key,
      jsonEncode(state.map((e) => e.toJson()).toList()),
    );
  }
}
