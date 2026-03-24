import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppNavItem {
  dashboard,
  create,
  settings,
}

class AppShell extends StatelessWidget {
  final String title;
  final AppNavItem current;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  const AppShell({
    super.key,
    required this.title,
    required this.current,
    required this.child,
    this.actions,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
      ),
      body: Column(
        children: [
          if (kIsWeb) const _WebNoticeBar(),
          Expanded(
            child: Row(
              children: [
                if (isWide) ...[
                  NavigationRail(
                    selectedIndex: current.index,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        selectedIcon: Icon(Icons.dashboard),
                        label: Text('控制台'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.add_box_outlined),
                        selectedIcon: Icon(Icons.add_box),
                        label: Text('新建'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings),
                        label: Text('设置'),
                      ),
                    ],
                    onDestinationSelected: (index) => _onNavTap(
                      context,
                      AppNavItem.values[index],
                    ),
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(
                  child: SafeArea(
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: current.index,
              onDestinationSelected: (index) => _onNavTap(
                context,
                AppNavItem.values[index],
              ),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: '控制台',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_box_outlined),
                  selectedIcon: Icon(Icons.add_box),
                  label: '新建',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: '设置',
                ),
              ],
            ),
    );
  }

  void _onNavTap(BuildContext context, AppNavItem item) {
    if (item == current) return;

    final target = switch (item) {
      AppNavItem.dashboard => '/',
      AppNavItem.create => '/create_project',
      AppNavItem.settings => '/settings',
    };
    context.go(target);
  }
}

class _WebNoticeBar extends StatelessWidget {
  const _WebNoticeBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.amber.withOpacity(0.12),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Colors.amber),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '网页模式建议优先使用小说/漫画流程。视频处理依赖本地 FFmpeg，建议在桌面端使用。',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
