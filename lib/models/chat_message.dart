enum MessageChannelType { direct, group }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.sentAt,
    required this.channelType,
    required this.channelId,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime sentAt;
  final MessageChannelType channelType;
  final String channelId;

  bool isFrom(String userId) => senderId == userId;
}
