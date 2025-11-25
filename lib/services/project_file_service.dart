import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/project_file.dart';

final FirebaseFirestore _firestore = FirebaseFirestore.instance;
final FirebaseStorage _storage = FirebaseStorage.instance;

CollectionReference<Map<String, dynamic>> _filesCollection(String projectId) {
  return _firestore.collection('projects').doc(projectId).collection('files');
}

Future<List<ProjectFile>> getProjectFiles(String projectId) async {
  final snapshot = await _filesCollection(
    projectId,
  ).orderBy('uploadedAt', descending: true).get();
  return snapshot.docs.map(ProjectFile.fromDocument).toList();
}

Future<ProjectFile> uploadProjectFile({
  required String projectId,
  required String fileName,
  required Uint8List data,
  required String contentType,
  required String userId,
}) async {
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final sanitizedName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final storagePath = 'projects/$projectId/files/${timestamp}_$sanitizedName';
  final ref = _storage.ref(storagePath);
  final uploadTask = ref.putData(
    data,
    SettableMetadata(
      contentType: contentType,
      customMetadata: {'uploadedBy': userId, 'projectId': projectId},
    ),
  );
  final snapshot = await uploadTask;
  final downloadUrl = await snapshot.ref.getDownloadURL();
  final size = snapshot.totalBytes;

  final docRef = await _filesCollection(projectId).add({
    'projectId': projectId,
    'fileName': fileName,
    'downloadUrl': downloadUrl,
    'storagePath': storagePath,
    'uploadedBy': userId,
    'uploadedAt': FieldValue.serverTimestamp(),
    'size': size,
  });
  final storedDoc = await docRef.get();
  return ProjectFile.fromDocument(storedDoc);
}

Future<void> deleteProjectFile({
  required String projectId,
  required ProjectFile file,
}) async {
  await _filesCollection(projectId).doc(file.id).delete();
  if (file.storagePath.isNotEmpty) {
    try {
      await _storage.ref(file.storagePath).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') rethrow;
    }
  }
}
