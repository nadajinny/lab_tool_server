import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectFile {
  const ProjectFile({
    required this.id,
    required this.projectId,
    required this.fileName,
    required this.downloadUrl,
    required this.storagePath,
    required this.uploadedBy,
    required this.uploadedAt,
    required this.size,
  });

  final String id;
  final String projectId;
  final String fileName;
  final String downloadUrl;
  final String storagePath;
  final String uploadedBy;
  final DateTime? uploadedAt;
  final int size;

  factory ProjectFile.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('프로젝트 파일 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? uploadedStamp = data['uploadedAt'] as Timestamp?;

    return ProjectFile(
      id: doc.id,
      projectId:
          data['projectId'] as String? ?? doc.reference.parent.parent?.id ?? '',
      fileName: data['fileName'] as String? ?? 'unknown',
      downloadUrl: data['downloadUrl'] as String? ?? '',
      storagePath: data['storagePath'] as String? ?? '',
      uploadedBy: data['uploadedBy'] as String? ?? 'unknown',
      uploadedAt: uploadedStamp?.toDate(),
      size: (data['size'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'fileName': fileName,
      'downloadUrl': downloadUrl,
      'storagePath': storagePath,
      'uploadedBy': uploadedBy,
      'uploadedAt': uploadedAt,
      'size': size,
    }..removeWhere((_, value) => value == null);
  }
}
