import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../models/friend.dart';
import '../services/user_directory.dart';
import '../state/auth_store.dart';
import '../state/group_store.dart';
import '../state/social_store.dart';
import '../widgets/page_scaffold.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  String? _selectedFriendId;
  bool _isGroupSelected = true;
  final TextEditingController _directMessageController = TextEditingController();
  final TextEditingController _groupMessageController = TextEditingController();

  @override
  void dispose() {
    _directMessageController.dispose();
    _groupMessageController.dispose();
    super.dispose();
  }

  Future<void> _handleAddFriend() async {
    final result = await showDialog<_AddFriendResult>(
      context: context,
      builder: (context) {
        final formKey = GlobalKey<FormState>();
        final uidController = TextEditingController();
        final nicknameController = TextEditingController();
        return AlertDialog(
          title: const Text('새 친구 추가'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: uidController,
                  decoration: const InputDecoration(
                    labelText: '친구 핸들',
                    hintText: '예: teammate#12345',
                  ),
                  autofocus: true,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '친구 핸들을 입력해주세요.';
                    }
                    if (!value.contains('#')) {
                      return '핸들 형식은 이름#숫자 입니다.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nicknameController,
                  decoration: const InputDecoration(
                    labelText: '표시 이름 (선택)',
                  ),
                ),
              ],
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
                  Navigator.of(context).pop(
                    _AddFriendResult(
                      userId: uidController.text.trim(),
                      nickname: nicknameController.text.trim().isEmpty
                          ? null
                          : nicknameController.text.trim(),
                    ),
                  );
                }
              },
              child: const Text('추가'),
            ),
          ],
        );
      },
    );

    if (!mounted || result == null) return;

    final socialStore = context.read<SocialStore>();
    final profile = await UserDirectory.fetchByHandle(result.userId);
    if (profile == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('해당 핸들을 가진 사용자를 찾을 수 없습니다.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    final friend = await socialStore.addFriend(profile: profile);

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (friend != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('${friend.displayName}님이 친구 목록에 추가되었습니다.')),
      );
      setState(() {
        _selectedFriendId ??= friend.userId;
      });
    } else if (socialStore.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(socialStore.errorMessage!),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _selectFriend(String friendId) {
    setState(() {
      _selectedFriendId = friendId;
      _isGroupSelected = false;
    });
  }

  void _selectGroupChannel() {
    setState(() {
      _isGroupSelected = true;
    });
  }

  Future<void> _sendDirectMessage(
    SocialStore socialStore,
    AppUser? currentUser,
  ) async {
    final String? friendId = _selectedFriendId;
    if (friendId == null || currentUser == null) return;
    final text = _directMessageController.text.trim();
    if (text.isEmpty) return;
    await socialStore.sendDirectMessage(
      friendId: friendId,
      sender: currentUser,
      content: text,
    );
    _directMessageController.clear();
  }

  Future<void> _sendGroupMessage(
    SocialStore socialStore,
    AppUser? currentUser,
    GroupStore groupStore,
  ) async {
    final group = groupStore.currentGroup;
    if (group == null || currentUser == null) return;
    final text = _groupMessageController.text.trim();
    if (text.isEmpty) return;
    await socialStore.sendGroupMessage(
      groupId: group.id,
      groupName: group.name,
      sender: currentUser,
      content: text,
    );
    _groupMessageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final socialStore = context.watch<SocialStore>();
    final friends = socialStore.friends;
    final currentUser = context.watch<AuthStore>().user;
    final groupStore = context.watch<GroupStore>();
    final group = groupStore.currentGroup;
    final bool showGroupLoader =
        groupStore.isFetching && groupStore.groups.isEmpty;

    return PageContainer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: '메시지',
            subtitle: '좌측에서 채널을 선택해 친구 혹은 그룹 전체와 대화를 나눠보세요.',
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool useRow = constraints.maxWidth >= 900;
              final sidebar = _MessageSidebar(
                isGroupSelected: _isGroupSelected,
                selectedFriendId: _selectedFriendId,
                onSelectGroup: _selectGroupChannel,
                onSelectFriend: _selectFriend,
                onAddFriend: _handleAddFriend,
                friends: friends,
                errorMessage: socialStore.errorMessage,
                isGroupLoading: showGroupLoader,
                hasGroups: groupStore.groups.isNotEmpty,
                currentGroupName: group?.name,
              );
              final chatDetail = _isGroupSelected
                  ? _GroupMessageSection(
                      groupMessageController: _groupMessageController,
                      sendMessage: () =>
                          _sendGroupMessage(socialStore, currentUser, groupStore),
                    )
                  : _DirectMessageSection(
                      selectedFriendId: _selectedFriendId,
                      directMessageController: _directMessageController,
                      sendMessage: () =>
                          _sendDirectMessage(socialStore, currentUser),
                    );
              if (useRow) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 320, child: sidebar),
                    const SizedBox(width: 24),
                    Expanded(child: chatDetail),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sidebar,
                  const SizedBox(height: 24),
                  chatDetail,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DirectMessageSection extends StatelessWidget {
  const _DirectMessageSection({
    required this.selectedFriendId,
    required this.directMessageController,
    required this.sendMessage,
  });

  final String? selectedFriendId;
  final TextEditingController directMessageController;
  final VoidCallback sendMessage;

  @override
  Widget build(BuildContext context) {
    final socialStore = context.watch<SocialStore>();
    final currentUser = context.watch<AuthStore>().user;
    final Friend friend = socialStore.friends.firstWhere(
      (f) => f.userId == selectedFriendId,
      orElse: () => const Friend(userId: '', displayName: '', handle: ''),
    );
    final List<ChatMessage> messages = selectedFriendId == null
        ? const <ChatMessage>[]
        : socialStore.messagesForFriend(selectedFriendId!);

    return PageSection(
      title: '개인 메시지',
      description: selectedFriendId == null
          ? '친구를 선택하면 대화 내용이 표시됩니다.'
          : '${friend.displayName}님과의 대화',
      child: selectedFriendId == null
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('왼쪽에서 친구를 선택하거나 새 친구를 추가해주세요.'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MessageHistory(
                  messages: messages,
                  currentUserId: currentUser?.uid,
                ),
                const SizedBox(height: 12),
                _MessageComposer(
                  controller: directMessageController,
                  hintText: '메시지를 입력하세요',
                  onSend: currentUser == null ? null : sendMessage,
                ),
              ],
            ),
    );
  }
}

class _GroupMessageSection extends StatelessWidget {
  const _GroupMessageSection({
    required this.groupMessageController,
    required this.sendMessage,
  });

  final TextEditingController groupMessageController;
  final VoidCallback sendMessage;

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final socialStore = context.watch<SocialStore>();
    final currentUser = context.watch<AuthStore>().user;

    final bool showInitialLoader =
        groupStore.isFetching && groupStore.groups.isEmpty;
    if (showInitialLoader) {
      return PageSection(
        title: '그룹 메시지',
        description: '현재 선택된 그룹 구성원과 공지 또는 메모를 공유하세요.',
        child: const SizedBox(
          height: 180,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (groupStore.groups.isEmpty) {
      return const PageSection(
        title: '그룹 메시지',
        description: '그룹을 먼저 생성하거나 초대를 받아주세요.',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('참여 중인 그룹이 없어 메시지를 보낼 수 없습니다.'),
        ),
      );
    }

    final group = groupStore.currentGroup;
    if (group == null) {
      return const PageSection(
        title: '그룹 메시지',
        description: '좌측 사이드바에서 현재 작업할 그룹을 선택하세요.',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text('현재 작업 그룹을 선택하면 대화를 시작할 수 있습니다.'),
        ),
      );
    }

    final List<ChatMessage> messages = socialStore.groupMessagesFor(group.id);

    return PageSection(
      title: '그룹 메시지',
      description: '${group.name} 그룹 멤버 전체에게 전달됩니다.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MessageHistory(
            messages: messages,
            currentUserId: currentUser?.uid,
          ),
          const SizedBox(height: 12),
          _MessageComposer(
            controller: groupMessageController,
            hintText: '${group.name} 전체에게 보내기',
            onSend: currentUser == null ? null : sendMessage,
          ),
        ],
      ),
    );
  }
}

class _MessageSidebar extends StatelessWidget {
  const _MessageSidebar({
    required this.isGroupSelected,
    required this.selectedFriendId,
    required this.onSelectGroup,
    required this.onSelectFriend,
    required this.onAddFriend,
    required this.friends,
    required this.errorMessage,
    required this.isGroupLoading,
    required this.hasGroups,
    required this.currentGroupName,
  });

  final bool isGroupSelected;
  final String? selectedFriendId;
  final VoidCallback onSelectGroup;
  final ValueChanged<String> onSelectFriend;
  final VoidCallback onAddFriend;
  final List<Friend> friends;
  final String? errorMessage;
  final bool isGroupLoading;
  final bool hasGroups;
  final String? currentGroupName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: hasGroups ? onSelectGroup : null,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.groups),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: isGroupLoading
                        ? const Text('그룹 정보를 불러오는 중입니다...')
                        : hasGroups
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '그룹 전체 메시지',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    currentGroupName ?? '현재 작업 그룹을 선택하세요.',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              )
                            : const Text('참여 중인 그룹이 없습니다.'),
                  ),
                  Icon(
                    isGroupSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: onAddFriend,
          icon: const Icon(Icons.person_add_alt),
          label: const Text('친구 추가'),
        ),
        const SizedBox(height: 12),
        if (errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '친구 목록',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (friends.isEmpty)
                  const Text('아직 추가된 친구가 없습니다.')
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      final friend = friends[index];
                      final bool isSelected = friend.userId == selectedFriendId && !isGroupSelected;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                        leading: CircleAvatar(
                          child: Text(
                            friend.displayName.isNotEmpty
                                ? friend.displayName[0].toUpperCase()
                                : 'F',
                          ),
                        ),
                        title: Text(friend.displayName),
                        subtitle: Text('핸들: ${friend.handle}'),
                        trailing: Icon(
                          isSelected ? Icons.chat_bubble : Icons.chat_bubble_outline,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outline,
                        ),
                        onTap: () => onSelectFriend(friend.userId),
                      );
                    },
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemCount: friends.length,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageHistory extends StatelessWidget {
  const _MessageHistory({
    required this.messages,
    required this.currentUserId,
  });

  final List<ChatMessage> messages;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Container(
        height: 240,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text('아직 메시지가 없습니다. 첫 메시지를 보내보세요!'),
      );
    }

    final visibleMessages = messages.reversed.toList();
    return Container(
      height: 280,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView.builder(
        reverse: true,
        itemCount: visibleMessages.length,
        itemBuilder: (context, index) {
          final message = visibleMessages[index];
          final bool isMine = currentUserId != null &&
              message.senderId == currentUserId;
          final alignment =
              isMine ? Alignment.centerRight : Alignment.centerLeft;
          final bubbleColor = isMine
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surface;
          final textColor = isMine
              ? Theme.of(context).colorScheme.onPrimaryContainer
              : Theme.of(context).colorScheme.onSurface;

          return Align(
            alignment: alignment,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(maxWidth: 320),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment:
                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    isMine ? '나' : message.senderName,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: textColor.withValues(alpha: 0.8),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.content,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: textColor,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.sentAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: textColor.withValues(alpha: 0.7),
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatTime(DateTime time) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}';
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.hintText,
    required this.onSend,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: hintText,
            ),
            onSubmitted: (_) => onSend?.call(),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          onPressed: onSend,
          icon: const Icon(Icons.send),
          label: const Text('보내기'),
        ),
      ],
    );
  }
}

class _AddFriendResult {
  const _AddFriendResult({required this.userId, this.nickname});

  final String userId;
  final String? nickname;
}
