import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectNote {
  const ProjectNote({
    required this.id,
    required this.projectId,
    required this.title,
    required this.content,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String content;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ProjectNote.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('프로젝트 노트 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? createdStamp = data['createdAt'] as Timestamp?;
    final Timestamp? updatedStamp = data['updatedAt'] as Timestamp?;

    return ProjectNote(
      id: doc.id,
      projectId:
          data['projectId'] as String? ?? doc.reference.parent.parent?.id ?? '',
      title: data['title'] as String? ?? '제목 없음',
      content: data['content'] as String? ?? '',
      createdBy: data['createdBy'] as String? ?? 'unknown',
      createdAt: createdStamp?.toDate(),
      updatedAt: updatedStamp?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'title': title,
      'content': content,
      'createdBy': createdBy,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    }..removeWhere((_, value) => value == null);
  }
}
