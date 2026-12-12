/// One card from a listing page.
class VideoModel {
  const VideoModel({
    required this.id,
    required this.title,
    required this.detailUrl,
    this.thumbnailUrl = '',
    this.duration = '',
    this.views = 0,
    this.ratingPercent = 0,
    this.votes = 0,
    this.comments = 0,
    this.addedText = '',
    this.badges = const <String>[],
    this.isHd = false,
  });

  final String id;
  final String title;
  final String detailUrl;
  final String thumbnailUrl;
  final String duration;
  final int views;
  final double ratingPercent;
  final int votes;
  final int comments;
  final String addedText;
  final List<String> badges;
  final bool isHd;

  String get primaryBadge => badges.isEmpty ? '' : badges.first;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'detailUrl': detailUrl,
        'thumbnailUrl': thumbnailUrl,
        'duration': duration,
        'views': views,
        'ratingPercent': ratingPercent,
        'votes': votes,
        'comments': comments,
        'addedText': addedText,
        'badges': badges,
        'isHd': isHd,
      };

  factory VideoModel.fromJson(Map<String, dynamic> json) {
    return VideoModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      detailUrl: json['detailUrl'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      duration: json['duration'] as String? ?? '',
      views: (json['views'] as num?)?.toInt() ?? 0,
      ratingPercent: (json['ratingPercent'] as num?)?.toDouble() ?? 0,
      votes: (json['votes'] as num?)?.toInt() ?? 0,
      comments: (json['comments'] as num?)?.toInt() ?? 0,
      addedText: json['addedText'] as String? ?? '',
      badges:
          (json['badges'] as List?)?.map((e) => '$e').toList() ?? const <String>[],
      isHd: json['isHd'] as bool? ?? false,
    );
  }
}
