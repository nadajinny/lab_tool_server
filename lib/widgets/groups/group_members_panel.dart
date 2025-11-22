import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/group.dart';
import '../../state/auth_store.dart';
import '../../state/group_store.dart';

/// Displays the full member list for a specific group.
class GroupMembersPanel extends StatefulWidget {
  const GroupMembersPanel({
    super.key,
    required this.group,
    this.listHeight,
  });

  final Group group;
  final double? listHeight;

  @override
  State<GroupMembersPanel> createState() => _GroupMembersPanelState();
}

class _GroupMembersPanelState extends State<GroupMembersPanel> {
  bool _requestedInitialFetch = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requestedInitialFetch) {
      _requestedInitialFetch = true;
      _requestMembersAfterFrame();
    }
  }

  @override
  void didUpdateWidget(covariant GroupMembersPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.id != widget.group.id) {
      _requestMembersAfterFrame(forceRefresh: true);
    }
  }

  void _maybeRequestMembers({bool forceRefresh = false}) {
    final store = context.read<GroupStore>();
    final members = store.membersForGroup(widget.group.id);
    final bool isLoading = store.isFetchingMembers(widget.group.id);
    if (forceRefresh || (!isLoading && members == null)) {
      store.fetchMembersOfGroup(
        widget.group.id,
        forceRefresh: forceRefresh,
      );
    }
  }

  void _requestMembersAfterFrame({bool forceRefresh = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeRequestMembers(forceRefresh: forceRefresh);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final theme = Theme.of(context);
    final members = groupStore.membersForGroup(widget.group.id);
    final bool membersLoading = groupStore.isFetchingMembers(widget.group.id);
    final bool hasError = groupStore.hasMemberLoadError(widget.group.id);
    final String? currentUserId = context.watch<AuthStore>().user?.uid;

    Widget buildMemberList() {
      if (membersLoading && (members == null || members.isEmpty)) {
        return const Center(child: CircularProgressIndicator());
      }
      if (hasError && (members == null || members.isEmpty)) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '멤버 목록을 불러오지 못했습니다.\n다시 시도해주세요.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _maybeRequestMembers(forceRefresh: true),
                icon: const Icon(Icons.refresh),
                label: const Text('다시 시도'),
              ),
            ],
          ),
        );
      }
      if (members == null) {
        return const Center(child: CircularProgressIndicator());
      }
      if (members.isEmpty) {
        return Center(
          child: Text(
            '현재 ${widget.group.name}에 등록된 멤버가 없습니다.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        );
      }

      final listView = ListView.separated(
        shrinkWrap: widget.listHeight == null,
        physics: widget.listHeight == null
            ? const NeverScrollableScrollPhysics()
            : null,
        itemCount: members.length,
        separatorBuilder: (_, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final member = members[index];
          final String handle = member.handle ?? '알 수 없음';
          final leadingText = handle.isNotEmpty ? handle[0].toUpperCase() : 'U';
          final bool isOwner = member.role == Role.owner;
          final bool isSelf = member.userId == currentUserId;
          final subtitle = StringBuffer('역할: ${isOwner ? 'Owner' : 'Member'}');
          if (isSelf) subtitle.write(' • 나');
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor:
                  isOwner ? theme.colorScheme.secondaryContainer : null,
              child: Text(
                leadingText,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isOwner ? theme.colorScheme.onSecondaryContainer : null,
                ),
              ),
            ),
            title: Text(handle, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              subtitle.toString(),
              style: theme.textTheme.bodySmall,
            ),
            trailing: isOwner
                ? Icon(
                    Icons.star,
                    size: 16,
                    color: theme.colorScheme.secondary,
                  )
                : null,
          );
        },
      );

      return widget.listHeight == null
          ? listView
          : SizedBox(height: widget.listHeight, child: listView);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.group.name} 멤버',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: '멤버 목록 새로고침',
                  onPressed:
                      membersLoading ? null : () => _maybeRequestMembers(forceRefresh: true),
                ),
              ],
            ),
            Text(
              members == null
                  ? '총 -명'
                  : '총 ${members.length}명 · ${widget.group.name}',
              style: theme.textTheme.bodySmall,
            ),
            if (hasError && members != null && members.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '멤버 목록을 최신 상태로 불러오지 못했습니다. 다시 시도해주세요.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            buildMemberList(),
          ],
        ),
      ),
    );
  }
}
