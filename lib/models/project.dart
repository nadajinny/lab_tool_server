import 'package:cloud_firestore/cloud_firestore.dart';

/// Stored status flag for a project doc. Maps to Firestore string values.
enum ProjectStatus {
  active('ACTIVE'),
  archived('ARCHIVED');

  const ProjectStatus(this.value);
  final String value;
}

ProjectStatus projectStatusFromString(String? value) {
  if (value == null) return ProjectStatus.active;
  return ProjectStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => ProjectStatus.active,
  );
}

String projectStatusToString(ProjectStatus status) => status.value;

/// Immutable representation of a Firestore project document.
class Project {
  const Project({
    required this.id,
    required this.groupId,
    required this.name,
    required this.description,
    required this.status,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String name;
  final String description;
  final ProjectStatus status;
  final String createdBy;
  final DateTime? createdAt;

  factory Project.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('프로젝트 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? timestamp = data['createdAt'] as Timestamp?;
    final String? description = data['description'] as String?;

    return Project(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      name: data['name'] as String? ?? '이름 없음',
      description: description ?? '',
      status: projectStatusFromString(data['status'] as String?),
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: timestamp?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'description': description,
      'status': projectStatusToString(status),
      'createdBy': createdBy,
      'createdAt': createdAt,
    }..removeWhere((_, value) => value == null);
  }
}
