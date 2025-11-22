import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../models/friend.dart';
import '../models/user_profile.dart';
import 'auth_store.dart';

class SocialStore extends ChangeNotifier {
  SocialStore() {
    _seedMockData();
  }

  final List<Friend> _friends = <Friend>[];
  final Map<String, List<ChatMessage>> _directMessages =
      <String, List<ChatMessage>>{};
  final Map<String, List<ChatMessage>> _groupMessages =
      <String, List<ChatMessage>>{};

  String? _errorMessage;
  int _messageCounter = 0;

  List<Friend> get friends => List.unmodifiable(_friends);
  String? get errorMessage => _errorMessage;

  List<ChatMessage> messagesForFriend(String friendId) {
    return List.unmodifiable(_directMessages[friendId] ?? const <ChatMessage>[]);
  }

  List<ChatMessage> groupMessagesFor(String groupId) {
    return List.unmodifiable(_groupMessages[groupId] ?? const <ChatMessage>[]);
  }

  Future<Friend?> addFriend({required UserProfile profile}) async {
    if (_friends.any((friend) => friend.userId == profile.uid)) {
      _setError('이미 추가된 친구입니다.');
      return null;
    }
    final friend = Friend(
      userId: profile.uid,
      displayName: profile.displayName,
      handle: profile.handle,
      photoUrl: profile.photoUrl,
    );
    _friends.add(friend);
    _directMessages[friend.userId] = <ChatMessage>[];
    _setError(null);
    notifyListeners();
    return friend;
  }

  Future<void> sendDirectMessage({
    required String friendId,
    required AppUser sender,
    required String content,
  }) async {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) return;
    final List<ChatMessage> target =
        _directMessages.putIfAbsent(friendId, () => <ChatMessage>[]);
    target.add(
      ChatMessage(
        id: _nextMessageId(),
        senderId: sender.uid,
        senderName: sender.displayName ?? '나',
        content: trimmed,
        sentAt: DateTime.now(),
        channelType: MessageChannelType.direct,
        channelId: friendId,
      ),
    );
    notifyListeners();
  }

  Future<void> sendGroupMessage({
    required String groupId,
    required String groupName,
    required AppUser sender,
    required String content,
  }) async {
    final String trimmed = content.trim();
    if (trimmed.isEmpty) return;
    final List<ChatMessage> target =
        _groupMessages.putIfAbsent(groupId, () => <ChatMessage>[]);
    target.add(
      ChatMessage(
        id: _nextMessageId(),
        senderId: sender.uid,
        senderName: sender.displayName ?? '나',
        content: trimmed,
        sentAt: DateTime.now(),
        channelType: MessageChannelType.group,
        channelId: groupId,
      ),
    );
    notifyListeners();
  }

  void _seedMockData() {
    final Friend alex = Friend(
      userId: 'alex.dev.seed',
      displayName: 'Alex Dev',
      handle: 'alex.dev#10001',
    );
    final Friend minji = Friend(
      userId: 'minji.pm.seed',
      displayName: 'Minji PM',
      handle: 'minji.pm#20001',
    );
    _friends.addAll(<Friend>[alex, minji]);

    _directMessages[alex.userId] = <ChatMessage>[
      ChatMessage(
        id: _nextMessageId(),
        senderId: alex.userId,
        senderName: alex.displayName,
        content: '이번 주 스프린트 보드 확인했어?',
        sentAt: DateTime.now().subtract(const Duration(minutes: 42)),
        channelType: MessageChannelType.direct,
        channelId: alex.userId,
      ),
      ChatMessage(
        id: _nextMessageId(),
        senderId: alex.userId,
        senderName: alex.displayName,
        content: '데이터 파이프라인 태스크 도움이 필요하면 알려줘!',
        sentAt: DateTime.now().subtract(const Duration(minutes: 38)),
        channelType: MessageChannelType.direct,
        channelId: alex.userId,
      ),
    ];

    _directMessages[minji.userId] = <ChatMessage>[
      ChatMessage(
        id: _nextMessageId(),
        senderId: minji.userId,
        senderName: minji.displayName,
        content: '회의 초대 보냈어. 시간 괜찮니?',
        sentAt: DateTime.now().subtract(const Duration(hours: 2)),
        channelType: MessageChannelType.direct,
        channelId: minji.userId,
      ),
    ];
  }

  String _nextMessageId() => 'msg_${_messageCounter++}';

  void _setError(String? message) {
    if (_errorMessage == message) return;
    _errorMessage = message;
    notifyListeners();
  }
}
