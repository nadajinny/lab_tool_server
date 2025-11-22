import 'package:cloud_firestore/cloud_firestore.dart';

/// Role of a user inside a specific group.
enum Role { owner, member }

/// Converts a [Role] to the value stored in Firestore.
String roleToString(Role role) => role.name;

/// Parses a [Role] string from Firestore, defaults to [Role.member].
Role roleFromString(String? value) {
  if (value == null) return Role.member;
  return Role.values.firstWhere(
    (role) => role.name == value,
    orElse: () => Role.member,
  );
}

/// Immutable view of a group document.
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String createdBy;
  final DateTime? createdAt;

  factory Group.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('그룹 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? timestamp = data['createdAt'] as Timestamp?;
    return Group(
      id: data['id'] as String? ?? doc.id,
      name: data['name'] as String? ?? '이름 없음',
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: timestamp?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'createdBy': createdBy,
      'createdAt': createdAt,
    }..removeWhere((key, value) => value == null);
  }
}

/// Represents the membership link between a user and a group.
class GroupMember {
  const GroupMember({
    required this.groupId,
    required this.userId,
    required this.role,
    this.handle,
  });

  final String groupId;
  final String userId;
  final Role role;
  final String? handle;

  factory GroupMember.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('멤버 문서가 비어 있습니다. (id: ${doc.id})');
    }
    return GroupMember(
      groupId: data['groupId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      role: roleFromString(data['role'] as String?),
      handle: data['handle'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'userId': userId,
      'role': roleToString(role),
      if (handle != null) 'handle': handle,
    };
  }

  GroupMember copyWith({String? handle}) {
    return GroupMember(
      groupId: groupId,
      userId: userId,
      role: role,
      handle: handle ?? this.handle,
    );
  }

  static String compositeId(String groupId, String userId) =>
      '${groupId}_$userId';
}
