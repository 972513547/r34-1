import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/feed_query.dart';
import '../../providers/settings_providers.dart';
import '../../providers/history_providers.dart';
import '../../providers/video_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const List<double> _speeds = [0.75, 1, 1.25, 1.5, 2];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _section('个性化'),
          _card([
            _row(
              title: '每行卡片数',
              subtitle: '列表与搜索结果的网格列数',
              trailing: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 2, label: Text('2')),
                  ButtonSegment(value: 3, label: Text('3')),
                ],
                selected: {settings.columns},
                onSelectionChanged: (value) =>
                    notifier.update(settings.copyWith(columns: value.first)),
              ),
            ),
            const Divider(height: 1),
            _row(
              title: '默认排序',
              subtitle: '打开搜索页时的初始排序',
              trailing: DropdownButton<SearchSort>(
                value: settings.defaultSort,
                underline: const SizedBox.shrink(),
                items: [
                  for (final sort in SearchSort.values)
                    DropdownMenuItem(value: sort, child: Text(sort.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  notifier.update(settings.copyWith(defaultSort: value));
                },
              ),
            ),
          ]),
          _section('播放'),
          _card([
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('打开即播放'),
              subtitle: const Text('关闭后进入播放页停在首帧'),
              value: settings.autoPlay,
              onChanged: (value) =>
                  notifier.update(settings.copyWith(autoPlay: value)),
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('优先最高清晰度'),
              subtitle: const Text('关闭则从最低清晰度开始'),
              value: settings.preferHighestQuality,
              onChanged: (value) => notifier
                  .update(settings.copyWith(preferHighestQuality: value)),
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('横滑调进度'),
              subtitle: const Text('在画面上左右拖动跳转'),
              value: settings.dragSeekEnabled,
              onChanged: (value) =>
                  notifier.update(settings.copyWith(dragSeekEnabled: value)),
            ),
            const Divider(height: 1),
            _row(
              title: '默认倍速',
              subtitle: '进入播放页时使用的速度',
              trailing: DropdownButton<double>(
                value: _speeds.contains(settings.defaultSpeed)
                    ? settings.defaultSpeed
                    : 1,
                underline: const SizedBox.shrink(),
                items: [
                  for (final speed in _speeds)
                    DropdownMenuItem(value: speed, child: Text('${speed}x')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  notifier.update(settings.copyWith(defaultSpeed: value));
                },
              ),
            ),
          ]),
          _section('数据'),
          _card([
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.restore),
              title: const Text('恢复默认设置'),
              subtitle: const Text('不影响收藏与年龄确认'),
              onTap: () => notifier.reset(),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_sweep_outlined),
              title: const Text('清空本地收藏'),
              subtitle: Text(
                '当前 ${ref.watch(favoritesProvider).length} 条',
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('清空收藏？'),
                    content: const Text('这个操作不能撤销。'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('清空'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await ref.read(favoritesProvider.notifier).clear();
              },
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history),
              title: const Text('清空浏览历史'),
              subtitle: Text(
                '当前 ${ref.watch(historyProvider).length} 条',
              ),
              onTap: () => ref.read(historyProvider.notifier).clear(),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.verified_user_outlined),
              title: const Text('重置年龄确认'),
              subtitle: const Text('下次启动会再次询问'),
              onTap: () => ref.read(ageConfirmedProvider.notifier).reset(),
            ),
          ]),
          _section('关于'),
          _card([
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline),
              title: Text('R34 Client'),
              subtitle: Text('本地 Flutter 客户端 · 无账号体系 · 仅限 18+'),
            ),
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '解析依赖站点当前 HTML 结构，改版即失效。\n'
                '站点可能对部分地区或高频请求返回 403 或验证页。\n'
                '播放地址带时效令牌，过期需要重新进入详情页。',
                style: TextStyle(color: AppTheme.muted, height: 1.6),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: children),
      ),
    );
  }

  Widget _row({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
