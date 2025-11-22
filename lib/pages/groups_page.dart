import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/group.dart';
import '../services/user_directory.dart';
import '../state/auth_store.dart';
import '../state/group_store.dart';
import '../widgets/group_scoped_widgets.dart';
import '../widgets/page_scaffold.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  Future<void> _handleRefresh(GroupStore store) => store.fetchMyGroups();

  Future<void> _handleCreateGroup(BuildContext context) async {
    final groupStore = context.read<GroupStore>();
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('새 그룹 만들기'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '그룹 이름',
                hintText: '예: 데이터 분석팀',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '그룹 이름을 입력해주세요.';
                }
                if (value.trim().length < 2) {
                  return '2글자 이상 입력해주세요.';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(context).pop(controller.text.trim());
                }
              },
              child: const Text('생성'),
            ),
          ],
        );
      },
    );

    if (result == null || !context.mounted) return;

    final createdId = await groupStore.createGroup(result);
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (createdId != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('새 그룹이 생성되었습니다. (ID: $createdId)')),
      );
    } else if (groupStore.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(groupStore.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _handleAddMember(BuildContext context, Group group) async {
    final groupStore = context.read<GroupStore>();
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    final userId = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('멤버 추가 - ${group.name}'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: '사용자 핸들',
                helperText: '예: username#12345',
              ),
              autofocus: true,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '사용자 핸들을 입력해주세요.';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(context).pop(controller.text.trim());
                }
              },
              child: const Text('추가'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (userId == null || !context.mounted) return;

    final profile = await UserDirectory.fetchByHandle(userId);
    if (!context.mounted) return;
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('해당 핸들을 가진 사용자를 찾을 수 없습니다.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    final success = await groupStore.addMemberToGroup(
      group: group,
      memberUserId: profile.uid,
    );

    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (success) {
      messenger.showSnackBar(
        SnackBar(content: Text('${profile.handle} 사용자를 추가했습니다.')),
      );
    } else if (groupStore.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(groupStore.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _handleSelectGroup(BuildContext context, Group group) {
    final groupStore = context.read<GroupStore>();
    final bool didChange = groupStore.selectGroup(group.id);
    final messenger = ScaffoldMessenger.of(context);
    final text = didChange
        ? '현재 작업 그룹이 ${group.name} 으로 변경되었습니다.'
        : '이미 ${group.name} 그룹을 사용 중입니다.';
    messenger.showSnackBar(SnackBar(content: Text(text)));
    context.go('/app/groups/${group.id}');
  }

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final groups = groupStore.groups;
    final errorMessage = groupStore.errorMessage;
    final bool showInitialLoader = groupStore.isFetching && groups.isEmpty;
    final currentUserId = context.watch<AuthStore>().user?.uid;
    final theme = Theme.of(context);

    return PageContainer(
      child: RefreshIndicator(
        onRefresh: () => _handleRefresh(groupStore),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            PageHeader(
              title: '그룹 관리',
              subtitle: '내가 속한 팀/그룹을 조회하고 직접 생성할 수 있는 화면입니다.',
              actions: [
                FilledButton.icon(
                  onPressed:
                      groupStore.isCreating ? null : () => _handleCreateGroup(context),
                  icon: const Icon(Icons.add),
                  label: Text(groupStore.isCreating ? '생성 중...' : '새 그룹 만들기'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      groupStore.isFetching ? null : () => groupStore.fetchMyGroups(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('새로고침'),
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
            PageSection(
              title: '내 그룹 목록',
              description: '목록을 새로고침하거나 필요한 그룹의 멤버를 빠르게 관리하세요.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (groupStore.isFetching && groups.isNotEmpty)
                    const LinearProgressIndicator(),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          errorMessage,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (showInitialLoader)
                    const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (groups.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          '아직 참여 중인 그룹이 없습니다.\n새 그룹을 만들어보세요.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final group in groups) ...[
                          _GroupCard(
                            group: group,
                            isAddingMember: groupStore.isAddingMember(group.id),
                            role: groupStore.roleForGroup(group.id),
                            currentUserId: currentUserId,
                            isSelected: groupStore.currentGroupId == group.id,
                            onSelect: () => _handleSelectGroup(context, group),
                            onAddMember: () => _handleAddMember(context, group),
                            onManageMembers: () =>
                                context.go('/app/groups/${group.id}'),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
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

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.isAddingMember,
    required this.role,
    required this.currentUserId,
    required this.isSelected,
    required this.onSelect,
    required this.onAddMember,
    required this.onManageMembers,
  });

  final Group group;
  final bool isAddingMember;
  final Role? role;
  final String? currentUserId;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onAddMember;
  final VoidCallback onManageMembers;

  bool get _isOwner =>
      role == Role.owner || (currentUserId != null && currentUserId == group.createdBy);

  @override
  Widget build(BuildContext context) {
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
              subtitle: Text(
                _formatDate(group.createdAt),
              ),
              trailing: TextButton(
                onPressed: onSelect,
                child: Text(isSelected ? '선택됨' : '현재로 설정'),
              ),
              onTap: onManageMembers,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.people_alt),
                    onPressed: onManageMembers,
                    label: const Text('멤버 목록 보기'),
                  ),
                  if (_isOwner)
                    TextButton.icon(
                      icon: const Icon(Icons.person_add),
                      onPressed: isAddingMember ? null : onAddMember,
                      label: Text(isAddingMember ? '추가 중...' : '멤버 추가'),
                    ),
                ],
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
