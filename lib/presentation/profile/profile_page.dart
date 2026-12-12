import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/video_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favCount = ref.watch(favoritesProvider).length;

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
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.cloud_outlined),
          title: Text('数据来源'),
          subtitle: Text('实时请求公开列表页并解析 HTML，不使用本地样例数据'),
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
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: () async {
            await ref.read(ageConfirmedProvider.notifier).reset();
          },
          child: const Text('重置年龄确认（下次启动将再次询问）'),
        ),
      ],
    );
  }
}