import 'package:flutter_test/flutter_test.dart';
import 'package:r34_client/data/models/history_entry.dart';
import 'package:r34_client/data/models/video_model.dart';

void main() {
  const video = VideoModel(
    id: '4775885',
    title: 'Roleplay with Futa Wife 2',
    detailUrl: 'https://rule34video.com/video/4775885/roleplay-with-futa-wife-2/',
    thumbnailUrl: 'https://rule34video.com/preview.jpg',
    duration: '1:18',
    views: 2900,
  );

  test('history entry survives a json round trip', () {
    final entry = HistoryEntry(
      video: video,
      viewedAt: DateTime.fromMillisecondsSinceEpoch(1765000000000),
    );
    final restored = HistoryEntry.fromJson(entry.toJson());

    expect(restored.video.id, video.id);
    expect(restored.video.title, video.title);
    expect(restored.video.detailUrl, video.detailUrl);
    expect(restored.video.duration, '1:18');
    expect(
      restored.viewedAt.millisecondsSinceEpoch,
      entry.viewedAt.millisecondsSinceEpoch,
    );
  });
}
