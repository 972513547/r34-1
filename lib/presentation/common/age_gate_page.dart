import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/video_providers.dart';

class AgeGatePage extends ConsumerWidget {
  const AgeGatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.warning_amber_rounded,
                  size: 72, color: AppTheme.accentSoft),
              const SizedBox(height: 16),
              const Text(
                '18+ 年龄确认',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                '本应用仅限年满 18 周岁的个人学习使用。内容可能包含成人向材料。禁止向未成年人展示，禁止上架应用商店。',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, height: 1.5),
              ),
              const SizedBox(height: 24),
              const Text(
                '真实抓取可能违反目标网站 ToS，存在法律与封禁风险；解析随时可能失效。继续即表示你已知悉这些限制。',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, height: 1.5, fontSize: 13),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () async {
                  await ref.read(ageConfirmedProvider.notifier).confirm();
                  if (context.mounted) context.go('/');
                },
                child: const Text('我已满 18 岁，进入'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('未确认年龄，无法使用本应用。')),
                  );
                },
                child: const Text('退出'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
