import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/app_providers.dart';
import '../database/app_database.dart';
import '../widgets/app_shell.dart';

class ProjectListScreen extends ConsumerWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(databaseProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return AppShell(
      title: 'SoulForge 控制台',
      current: AppNavItem.dashboard,
      actions: [
        TextButton.icon(
          onPressed: () => context.push('/create_project'),
          icon: const Icon(Icons.add),
          label: const Text('新建项目'),
        ),
        const SizedBox(width: 8),
      ],
      child: StreamBuilder<List<CharacterCard>>(
        stream: database.select(database.characterCards).watch(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final cards = snapshot.data ?? [];

          if (cards.isEmpty) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, size: 46),
                        const SizedBox(height: 16),
                        Text(
                          '欢迎来到 SoulForge',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '还没有项目。先创建一个素材分析任务，即可在这里查看处理进度和角色卡结果。',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => context.push('/create_project'),
                          icon: const Icon(Icons.add),
                          label: const Text('创建第一个项目'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final doneCount = cards.where((c) => c.description.contains('分析完成')).length;
          final failedCount = cards.where((c) => c.description.contains('失败')).length;
          final latestCards = [...cards]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
            child: Column(
              children: [
                _BrandHero(total: cards.length),
                const SizedBox(height: 16),
                _SummaryHeader(
                  total: cards.length,
                  done: doneCount,
                  failed: failedCount,
                ),
                const SizedBox(height: 16),
                _RecentActivityTimeline(cards: latestCards.take(5).toList()),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isWide ? 2 : 1,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: isWide ? 2.8 : 2.4,
                    ),
                    itemCount: cards.length,
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      return _ProjectCard(
                        card: card,
                        onTap: () => context.push('/editor/${card.id}'),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create_project'),
        icon: const Icon(Icons.add),
        label: const Text('新项目'),
      ),
    );
  }
}

class _BrandHero extends StatelessWidget {
  final int total;

  const _BrandHero({required this.total});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 24,
              child: Icon(Icons.auto_awesome),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SoulForge Web Console', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '将小说、漫画、视频素材转换为角色卡。当前项目数：$total',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  final int total;
  final int done;
  final int failed;

  const _SummaryHeader({
    required this.total,
    required this.done,
    required this.failed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: '项目总数',
            value: '$total',
            icon: Icons.folder_copy_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: '已完成',
            value: '$done',
            icon: Icons.check_circle_outline,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: '失败',
            value: '$failed',
            icon: Icons.error_outline,
          ),
        ),
      ],
    );
  }
}

class _RecentActivityTimeline extends StatelessWidget {
  final List<CharacterCard> cards;

  const _RecentActivityTimeline({required this.cards});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('最近活动', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (cards.isEmpty)
              const Text('暂无活动记录')
            else
              ...cards.map(
                (card) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.circle, size: 10),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(card.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(
                              card.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTimeAgo(card.updatedAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    return '${diff.inDays} 天前';
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final CharacterCard card;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.card,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = card.description.contains('失败')
        ? '失败'
        : card.description.contains('分析完成')
            ? '完成'
            : '处理中';

    final statusColor = switch (status) {
      '完成' => Colors.greenAccent,
      '失败' => Colors.redAccent,
      _ => Colors.amberAccent,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.name,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(color: statusColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Text(
                  card.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('打开'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}