import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/group.dart';
import '../state/group_store.dart';
import '../widgets/group_scoped_widgets.dart';
import '../widgets/groups/group_members_panel.dart';
import '../widgets/page_scaffold.dart';

class GroupDetailPage extends StatelessWidget {
  const GroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final Group? group = _findGroup(groupStore.groups, groupId);

    final List<Widget> children = [
      PageHeader(
        title: group?.name ?? '그룹 상세',
        subtitle: group == null
            ? '그룹 정보를 불러오는 중입니다.'
            : '선택한 그룹의 작업 공간 정보와 멤버 목록을 확인하세요.',
        actions: [
          OutlinedButton.icon(
            onPressed: () => context.go('/app/groups'),
            icon: const Icon(Icons.list_alt),
            label: const Text('그룹 목록'),
          ),
        ],
      ),
      const SizedBox(height: 24),
      const PageSection(
        title: '현재 작업 공간',
        description: '선택된 그룹은 모든 페이지의 기본 작업 공간으로 사용됩니다.',
        child: CurrentWorkspaceBanner(useCard: false),
      ),
      const SizedBox(height: 24),
    ];

    if (group == null) {
      children.add(
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '그룹을 찾을 수 없습니다.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  '선택한 그룹이 삭제되었거나 접근 권한이 없습니다. 목록으로 돌아가 다시 선택해주세요.',
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.go('/app/groups'),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('목록으로 이동'),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      children.add(
        PageSection(
          title: '그룹 정보 & 멤버',
          description: '기본 정보를 확인하고 멤버 목록을 관리하세요.',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool showSidePanel = constraints.maxWidth >= 1000;
              final infoCard = _GroupInfoCard(
                group: group,
                role: groupStore.roleForGroup(group.id),
                isSelected: groupStore.currentGroupId == group.id,
                canManage: groupStore.canManageGroup(group.id),
                onSelectAsCurrent: () => _handleSelectGroup(context, groupStore, group),
              );
              final membersPanel = GroupMembersPanel(group: group);

              if (showSidePanel) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: infoCard),
                    const SizedBox(width: 24),
                    SizedBox(width: 360, child: membersPanel),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  infoCard,
                  const SizedBox(height: 24),
                  membersPanel,
                ],
              );
            },
          ),
        ),
      );
    }

    return PageContainer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: children,
      ),
    );
  }

  Group? _findGroup(List<Group> groups, String id) {
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  void _handleSelectGroup(
    BuildContext context,
    GroupStore store,
    Group group,
  ) {
    final bool didChange = store.selectGroup(group.id);
    final messenger = ScaffoldMessenger.of(context);
    final text = didChange
        ? '현재 작업 그룹이 ${group.name} 으로 변경되었습니다.'
        : '이미 ${group.name} 그룹을 사용 중입니다.';
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }
}

class _GroupInfoCard extends StatelessWidget {
  const _GroupInfoCard({
    required this.group,
    required this.role,
    required this.isSelected,
    required this.canManage,
    required this.onSelectAsCurrent,
  });

  final Group group;
  final Role? role;
  final bool isSelected;
  final bool canManage;
  final VoidCallback onSelectAsCurrent;

  bool get _isOwner => role == Role.owner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leadingText = group.name.isNotEmpty ? group.name[0].toUpperCase() : 'G';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(leadingText)),
              title: Text(group.name),
              subtitle: Text(_formatDate(group.createdAt)),
              trailing: Chip(
                avatar: Icon(
                  _isOwner ? Icons.workspace_premium : Icons.person_outline,
                  size: 16,
                ),
                label: Text(_isOwner ? 'Owner' : 'Member'),
              ),
            ),
            const Divider(),
            Text(
              '그룹 ID',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            SelectableText(
              group.id,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '현재 작업 그룹 상태',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            Text(
              isSelected ? '이 그룹을 현재 작업 공간으로 사용 중입니다.' : '다른 그룹을 작업 공간으로 사용 중입니다.',
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: isSelected ? null : onSelectAsCurrent,
                icon: const Icon(Icons.check_circle),
                label: Text(isSelected ? '현재 사용 중' : '현재 작업 그룹으로 설정'),
              ),
            ),
            if (!canManage)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  'Owner 권한이 있는 사용자만 멤버를 관리할 수 있습니다.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '생성일: 서버 시간 대기중';
    }
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '생성일: ${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}
