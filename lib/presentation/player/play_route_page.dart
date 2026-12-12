import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/video_providers.dart';
import 'stream_player_page.dart';

class PlayRoutePage extends ConsumerWidget {
  const PlayRoutePage({super.key, required this.pageUrl});

  final String pageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pageUrl.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('播放')),
        body: const Center(child: Text('缺少详情地址')),
      );
    }

    final async = ref.watch(detailProvider(pageUrl));

    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('播放')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('播放')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$error', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(detailProvider(pageUrl)),
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (detail) => StreamPlayerPage(
        title: detail.title,
        sources: detail.sources,
      ),
    );
  }
}
