import 'feed_query.dart';

/// Preferences that change how lists and the player behave.
class AppSettings {
  const AppSettings({
    this.columns = 2,
    this.defaultSort = SearchSort.newest,
    this.autoPlay = true,
    this.defaultSpeed = 1,
    this.preferHighestQuality = true,
    this.dragSeekEnabled = true,
  });

  /// Grid columns on every listing screen.
  final int columns;

  /// Sort applied when a search screen is opened fresh.
  final SearchSort defaultSort;

  final bool autoPlay;
  final double defaultSpeed;

  /// Start at the best available quality instead of the lowest.
  final bool preferHighestQuality;

  /// Horizontal drag to seek on the player.
  final bool dragSeekEnabled;

  AppSettings copyWith({
    int? columns,
    SearchSort? defaultSort,
    bool? autoPlay,
    double? defaultSpeed,
    bool? preferHighestQuality,
    bool? dragSeekEnabled,
  }) {
    return AppSettings(
      columns: columns ?? this.columns,
      defaultSort: defaultSort ?? this.defaultSort,
      autoPlay: autoPlay ?? this.autoPlay,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      preferHighestQuality: preferHighestQuality ?? this.preferHighestQuality,
      dragSeekEnabled: dragSeekEnabled ?? this.dragSeekEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'columns': columns,
      'defaultSort': defaultSort.name,
      'autoPlay': autoPlay,
      'defaultSpeed': defaultSpeed,
      'preferHighestQuality': preferHighestQuality,
      'dragSeekEnabled': dragSeekEnabled,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      columns: (json['columns'] as num?)?.toInt() ?? 2,
      defaultSort: SearchSort.values.firstWhere(
        (e) => e.name == json['defaultSort'],
        orElse: () => SearchSort.newest,
      ),
      autoPlay: json['autoPlay'] as bool? ?? true,
      defaultSpeed: (json['defaultSpeed'] as num?)?.toDouble() ?? 1,
      preferHighestQuality: json['preferHighestQuality'] as bool? ?? true,
      dragSeekEnabled: json['dragSeekEnabled'] as bool? ?? true,
    );
  }
}
