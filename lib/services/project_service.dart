import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/project.dart';

final FirebaseFirestore _firestore = FirebaseFirestore.instance;

/// Creates a new project document inside the `projects` collection.
Future<String> createProject({
  required String groupId,
  required String name,
  String? description,
  required String currentUserId,
}) async {
  final trimmedName = name.trim();
  if (trimmedName.isEmpty) {
    throw ArgumentError('프로젝트 이름을 입력해주세요.');
  }

  final docRef = await _firestore.collection('projects').add({
    'groupId': groupId,
    'name': trimmedName,
    'description': description?.trim() ?? '',
    'status': projectStatusToString(ProjectStatus.active),
    'createdAt': FieldValue.serverTimestamp(),
    'createdBy': currentUserId,
  });

  return docRef.id;
}

/// Fetches every project that belongs to [groupId], ordered by newest first.
Future<List<Project>> getProjectsForGroup(String groupId) async {
  final query = _firestore
      .collection('projects')
      .where('groupId', isEqualTo: groupId)
      .orderBy('createdAt', descending: true);

  final snapshot = await query.get();
  return snapshot.docs.map(Project.fromDocument).toList();
}
