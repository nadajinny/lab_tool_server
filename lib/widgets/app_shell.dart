import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/group.dart';
import '../state/auth_store.dart';
import '../state/group_store.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.state, required this.child});

  final GoRouterState state;
  final Widget child;

  static const List<_NavigationItem> _destinations = [
    _NavigationItem(
      path: '/app/dashboard',
      label: '대시보드',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    _NavigationItem(
      path: '/app/groups',
      label: '그룹',
      icon: Icons.group_outlined,
      selectedIcon: Icons.group,
    ),
    _NavigationItem(
      path: '/app/projects',
      label: '프로젝트',
      icon: Icons.view_list_outlined,
      selectedIcon: Icons.view_list,
    ),
    _NavigationItem(
      path: '/app/messages',
      label: '메시지',
      icon: Icons.chat_bubble_outline,
      selectedIcon: Icons.chat_bubble,
    ),
  ];

  void _handleDestinationTap(BuildContext context, int index) {
    final destination = _destinations[index];
    final String currentLocation = state.matchedLocation;
    if (currentLocation.startsWith(destination.path)) {
      return;
    }
    String targetPath = destination.path;
    if (destination.path == '/app/groups') {
      final String? selectedGroupId = context.read<GroupStore>().currentGroupId;
      if (selectedGroupId != null) {
        targetPath = '/app/groups/$selectedGroupId';
      }
    }
    context.go(targetPath);
  }

  @override
  Widget build(BuildContext context) {
    final AuthStore authStore = context.watch<AuthStore>();
    final AppUser? user = authStore.user;
    final profile = authStore.profile;
    final String displayName =
        profile?.displayName ?? user?.displayName ?? '이름 없음';
    final String handle = profile?.handle ?? '확인 중';
    final bool showLoadingBar = authStore.isLoading;
    final String location = state.matchedLocation;
    int selectedIndex = _destinations.indexWhere(
      (destination) => location.startsWith(destination.path),
    );
    if (selectedIndex == -1) {
      selectedIndex = 0;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool useRail = constraints.maxWidth >= 900;

        return Scaffold(
          drawer: !useRail && user != null
              ? Drawer(child: GroupSidebar(isDrawer: true))
              : null,
          appBar: AppBar(
            title: const Text('Lab Tool'),
            actions: [
              if (user != null)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: user.photoUrl != null
                            ? NetworkImage(user.photoUrl!)
                            : null,
                        child: user.photoUrl == null
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '핸들 $handle',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      IconButton(
                        tooltip: '프로필 관리',
                        icon: const Icon(Icons.manage_accounts_outlined),
                        onPressed: () => context.go('/app/profile'),
                      ),
                      const SizedBox(width: 16),
                      FilledButton.icon(
                        onPressed: showLoadingBar ? null : authStore.signOut,
                        icon: const Icon(Icons.logout),
                        label: const Text('로그아웃'),
                      ),
                    ],
                  ),
                ),
            ],
            bottom: showLoadingBar
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(4),
                    child: LinearProgressIndicator(minHeight: 3),
                  )
                : null,
          ),
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      destinations: _destinations
                          .map(
                            (destination) => NavigationRailDestination(
                              icon: Icon(destination.icon),
                              selectedIcon: Icon(destination.selectedIcon),
                              label: Text(destination.label),
                            ),
                          )
                          .toList(),
                      selectedIndex: selectedIndex,
                      onDestinationSelected: (index) =>
                          _handleDestinationTap(context, index),
                      labelType: NavigationRailLabelType.all,
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Row(
                        children: [
                          if (user != null) ...[
                            SizedBox(
                              width: 260,
                              child: GroupSidebar(isDrawer: false),
                            ),
                            const VerticalDivider(width: 1),
                          ],
                          Expanded(child: child),
                        ],
                      ),
                    ),
                  ],
                )
              : child,
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      _handleDestinationTap(context, index),
                  destinations: _destinations
                      .map(
                        (destination) => NavigationDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.selectedIcon),
                          label: destination.label,
                        ),
                      )
                      .toList(),
                ),
        );
      },
    );
  }
}

class GroupSidebar extends StatelessWidget {
  const GroupSidebar({super.key, required this.isDrawer});

  final bool isDrawer;

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final groups = groupStore.groups;
    final bool isLoading = groupStore.isFetching && groups.isEmpty;
    final String? currentUserId = context.watch<AuthStore>().user?.uid;
    final theme = Theme.of(context);

    Widget buildGroupList() {
      if (isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (groups.isEmpty) {
        return Center(
          child: Text(
            '아직 참여 중인 그룹이 없습니다.\n그룹을 생성하거나 초대받아보세요.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        );
      }
      final visibleGroups = groups.take(10).toList();
      return ListView.separated(
        itemCount: visibleGroups.length + 1,
        separatorBuilder: (_, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index == 0) {
            final bool isSelected = groupStore.currentGroupId == null;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 18,
                backgroundColor:
                    isSelected ? theme.colorScheme.primaryContainer : null,
                child: Icon(
                  Icons.dashboard_customize,
                  size: 18,
                  color:
                      isSelected ? theme.colorScheme.onPrimaryContainer : null,
                ),
              ),
              title: const Text('전체 보기'),
              subtitle: Text(
                '모든 그룹 기준으로 보기',
                style: theme.textTheme.bodySmall,
              ),
              trailing: Icon(
                isSelected ? Icons.check_circle : Icons.chevron_right,
                size: 18,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
              selected: isSelected,
              onTap: () {
                groupStore.viewAllGroups();
                if (isDrawer) Navigator.of(context).pop();
              },
            );
          }
          final group = visibleGroups[index - 1];
          final leadingText = group.name.isNotEmpty
              ? group.name[0].toUpperCase()
              : 'G';
          final Role? role = groupStore.roleForGroup(group.id);
          final bool isOwner =
              role == Role.owner || currentUserId == group.createdBy;
          final String subtitleText =
              isOwner ? '역할: Owner' : '역할: Member';
          final bool isSelected = groupStore.currentGroupId == group.id;
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor:
                  isSelected ? theme.colorScheme.primaryContainer : null,
              child: Text(
                leadingText,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.onPrimaryContainer
                      : null,
                ),
              ),
            ),
            title: Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(subtitleText, style: theme.textTheme.bodySmall),
            trailing: Icon(
              isSelected ? Icons.check_circle : Icons.chevron_right,
              size: 18,
              color:
                  isSelected ? theme.colorScheme.primary : theme.colorScheme.outline,
            ),
            selected: isSelected,
            onTap: () {
              groupStore.selectGroup(group.id);
              if (isDrawer) Navigator.of(context).pop();
            },
          );
        },
      );
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, isDrawer ? 24 : 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('내 그룹', style: theme.textTheme.titleMedium),
                IconButton(
                  icon: const Icon(Icons.open_in_new),
                  tooltip: '그룹 화면으로 이동',
                  onPressed: () {
                    if (isDrawer) Navigator.of(context).pop();
                    final String? selectedGroupId = groupStore.currentGroupId;
                    if (selectedGroupId == null) {
                      context.go('/app/groups');
                    } else {
                      context.go('/app/groups/$selectedGroupId');
                    }
                  },
                ),
              ],
            ),
            Text(
              '최대 10개의 최근 그룹이 표시됩니다.\n항목을 탭하면 현재 작업 공간이 전환됩니다.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Expanded(child: buildGroupList()),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
