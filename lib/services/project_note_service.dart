import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/project_note.dart';

final FirebaseFirestore _firestore = FirebaseFirestore.instance;

CollectionReference<Map<String, dynamic>> _notesCollection(String projectId) {
  return _firestore.collection('projects').doc(projectId).collection('notes');
}

Future<List<ProjectNote>> getProjectNotes(String projectId) async {
  final snapshot = await _notesCollection(
    projectId,
  ).orderBy('createdAt', descending: true).get();
  return snapshot.docs.map(ProjectNote.fromDocument).toList();
}

Future<void> addProjectNote({
  required String projectId,
  required String title,
  required String content,
  required String userId,
}) async {
  await _notesCollection(projectId).add({
    'projectId': projectId,
    'title': title,
    'content': content,
    'createdBy': userId,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

Future<void> deleteProjectNote({
  required String projectId,
  required String noteId,
}) async {
  await _notesCollection(projectId).doc(noteId).delete();
}
