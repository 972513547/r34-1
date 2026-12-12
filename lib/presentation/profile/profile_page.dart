import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/history_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/video_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favCount = ref.watch(favoritesProvider).length;
    final historyCount = ref.watch(historyProvider).length;
    final columns = ref.watch(appSettingsProvider).columns;
    final sort = ref.watch(appSettingsProvider).defaultSort;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: AppTheme.accent,
            child: Icon(Icons.person),
          ),
          title: Text('本地用户'),
          subtitle: Text('18+ 个人客户端 · 无账号体系'),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.settings_outlined),
          title: const Text('设置'),
          subtitle: Text('每行 $columns 个 · 默认排序 ${sort.label}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/settings'),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.cloud_outlined),
          title: Text('数据来源'),
          subtitle: Text('实时请求公开列表页并解析 HTML，不使用本地样例数据'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history),
          title: const Text('浏览历史'),
          subtitle: Text('$historyCount 条'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/history'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.favorite_border),
          title: const Text('本地收藏'),
          subtitle: Text('$favCount 条'),
        ),
        const Divider(),
        const Text(
          '已知限制',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          '解析依赖站点当前 HTML 结构，改版即失效。\n'
          '站点可能对部分地区或高频请求返回 403 或验证页。\n'
          '播放地址带时效令牌，过期需要重新进入详情页。\n'
          '此类客户端无法上架 Google Play / App Store，只能侧载。\n'
          '仅限 18+ 个人使用。',
          style: TextStyle(color: AppTheme.muted, height: 1.6),
        ),
      ],
    );
  }
}
