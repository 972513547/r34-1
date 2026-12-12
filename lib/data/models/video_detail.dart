import 'video_model.dart';

class VideoSource {
  const VideoSource({required this.label, required this.url});

  final String label;
  final String url;
}

/// Everything the detail page shows, plus the playable quality list.
class VideoDetail {
  const VideoDetail({
    required this.id,
    required this.pageUrl,
    required this.title,
    this.description = '',
    this.thumbnailUrl = '',
    this.duration = '',
    this.durationSeconds = 0,
    this.uploadDate = '',
    this.views = 0,
    this.likes = 0,
    this.ratingPercent = 0,
    this.votes = 0,
    this.tags = const <String>[],
    this.models = const <String>[],
    this.uploader = '',
    this.sources = const <VideoSource>[],
  });

  final String id;
  final String pageUrl;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String duration;
  final int durationSeconds;
  final String uploadDate;
  final int views;
  final int likes;
  final double ratingPercent;
  final int votes;
  final List<String> tags;
  final List<String> models;
  final String uploader;
  final List<VideoSource> sources;

  VideoSource? get bestSource => sources.isEmpty ? null : sources.last;

  String get qualitySummary =>
      sources.map((s) => s.label).where((s) => s.isNotEmpty).join(' / ');

  VideoModel toVideoModel() {
    return VideoModel(
      id: id,
      title: title,
      detailUrl: pageUrl,
      thumbnailUrl: thumbnailUrl,
      duration: duration,
      views: views,
      ratingPercent: ratingPercent,
      votes: votes,
      badges: tags.take(2).toList(),
    );
  }
}
