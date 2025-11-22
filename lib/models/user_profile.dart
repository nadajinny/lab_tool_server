import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.userId,
    required this.tag,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String userId;
  final String tag;
  final String displayName;
  final String? photoUrl;

  String get handle => '$userId#$tag';

  factory UserProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw StateError('빈 사용자 프로필 문서입니다. (id: ${doc.id})');
    }
    final dynamic userIdRaw = data['userId'];
    final dynamic tagRaw = data['tag'];
    final String userId =
        (userIdRaw is String ? userIdRaw : userIdRaw?.toString() ?? 'user')
            .trim();
    final String tag =
        (tagRaw is String ? tagRaw : tagRaw?.toString() ?? '00000').padLeft(5, '0');
    return UserProfile(
      uid: data['uid'] as String? ?? doc.id,
      userId: userId.isEmpty ? 'user' : userId,
      tag: tag,
      displayName: data['displayName'] as String? ?? '사용자',
      photoUrl: data['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'userId': userId,
      'tag': tag,
      'handle': handle,
      'displayName': displayName,
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }
}
