import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/group.dart';
import '../state/group_store.dart';

class CurrentWorkspaceBanner extends StatelessWidget {
  const CurrentWorkspaceBanner({super.key, this.useCard = true});

  final bool useCard;

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final theme = Theme.of(context);
    final Group? currentGroup = groupStore.currentGroup;
    final bool showInitialLoader =
        groupStore.isFetching && groupStore.groups.isEmpty;

    Widget statusText;
    final List<Widget> metadata = <Widget>[];
    if (showInitialLoader) {
      statusText = const Text('그룹 정보를 불러오는 중입니다...');
    } else if (groupStore.groups.isEmpty) {
      statusText = const Text('아직 참여 중인 그룹이 없습니다. 새 그룹을 만들어주세요.');
    } else if (currentGroup == null) {
      statusText = const Text('작업할 그룹을 선택하면 이 영역이 업데이트됩니다.');
    } else {
      statusText = Text(
        currentGroup.name,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      );
      metadata
        ..add(const SizedBox(height: 4))
        ..add(
          Text('ID: ${currentGroup.id}', style: theme.textTheme.bodySmall),
        );
    }

    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.workspace_premium,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('현재 작업 공간', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                statusText,
                ...metadata,
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => context.go('/app/groups'),
            icon: const Icon(Icons.group_work_outlined),
            label: const Text('그룹 관리'),
          ),
        ],
      ),
    );

    if (!useCard) {
      final Color baseColor = theme.colorScheme.surfaceContainerHighest;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(24),
        ),
        child: content,
      );
    }

    return Card(child: content);
  }
}

typedef GroupScopedWidgetBuilder = Widget Function(
  BuildContext context,
  Group group,
);

class CurrentGroupGate extends StatelessWidget {
  const CurrentGroupGate({super.key, required this.builder});

  final GroupScopedWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final bool showInitialLoader =
        groupStore.isFetching && groupStore.groups.isEmpty;

    if (showInitialLoader) {
      return _GroupGateMessage(
        child: Row(
          children: const [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Expanded(child: Text('그룹 정보를 불러오는 중입니다...')),
          ],
        ),
      );
    }

    if (groupStore.groups.isEmpty) {
      return const _GroupGateMessage(
        child: Text('아직 참여 중인 그룹이 없습니다. 그룹을 생성하거나 초대를 받으세요.'),
      );
    }

    final Group? currentGroup = groupStore.currentGroup;
    if (currentGroup == null) {
      return const _GroupGateMessage(
        child: Text('목록에서 현재 작업할 그룹을 선택하면 프로젝트 데이터가 로딩됩니다.'),
      );
    }

    return builder(context, currentGroup);
  }
}

class _GroupGateMessage extends StatelessWidget {
  const _GroupGateMessage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}
