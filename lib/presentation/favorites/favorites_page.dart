import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/video_card.dart';
import '../../providers/settings_providers.dart';
import '../../providers/video_providers.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(favoritesProvider);
    final columns = ref.watch(appSettingsProvider).columns;
    if (items.isEmpty) {
      return const Center(
        child: Text(
          '还没有收藏。在详情页点爱心即可保存到本地。',
          style: TextStyle(color: AppTheme.muted),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: columns == 2 ? 0.78 : 0.72,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => VideoCard(video: items[index]),
    );
  }
}