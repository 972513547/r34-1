import 'video_model.dart';

/// One entry in the local viewing history.
class HistoryEntry {
  const HistoryEntry({required this.video, required this.viewedAt});

  final VideoModel video;
  final DateTime viewedAt;

  Map<String, dynamic> toJson() {
    return {
      'video': video.toJson(),
      'viewedAt': viewedAt.millisecondsSinceEpoch,
    };
  }

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      video: VideoModel.fromJson((json['video'] as Map).cast<String, dynamic>()),
      viewedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['viewedAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}
