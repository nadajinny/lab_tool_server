import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task.dart';

final FirebaseFirestore _firestore = FirebaseFirestore.instance;

Future<String> createTask({
  required String projectId,
  required String title,
  String? description,
  String? assigneeId,
  DateTime? dueDate,
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  required String currentUserId,
}) async {
  final trimmedTitle = title.trim();
  if (trimmedTitle.isEmpty) {
    throw ArgumentError('태스크 제목을 입력해주세요.');
  }

  final docRef = await _firestore.collection('tasks').add({
    'projectId': projectId,
    'title': trimmedTitle,
    'description': (description ?? '').trim(),
    'assigneeId': assigneeId?.trim(),
    'dueDate': dueDate != null ? Timestamp.fromDate(dueDate) : null,
    'status': taskStatusToString(status),
    'priority': taskPriorityToString(priority),
    'createdAt': FieldValue.serverTimestamp(),
    'createdBy': currentUserId,
  });

  return docRef.id;
}

Future<List<Task>> getTasksForProject(String projectId) async {
  final query = _firestore
      .collection('tasks')
      .where('projectId', isEqualTo: projectId)
      .orderBy('dueDate');
  final snapshot = await query.get();
  return snapshot.docs.map(Task.fromDocument).toList();
}

Future<void> updateTask({
  required String taskId,
  TaskStatus? status,
  TaskPriority? priority,
  String? assigneeId,
  bool updateAssignee = false,
  DateTime? dueDate,
  bool updateDueDate = false,
}) async {
  final Map<String, dynamic> updateData = {};
  if (status != null) {
    updateData['status'] = taskStatusToString(status);
  }
  if (priority != null) {
    updateData['priority'] = taskPriorityToString(priority);
  }
  if (updateAssignee) {
    final trimmed = (assigneeId ?? '').trim();
    updateData['assigneeId'] = trimmed.isEmpty ? null : trimmed;
  }
  if (updateDueDate) {
    updateData['dueDate'] = dueDate != null ? Timestamp.fromDate(dueDate) : null;
  }
  if (updateData.isEmpty) return;
  updateData['updatedAt'] = FieldValue.serverTimestamp();
  await _firestore.collection('tasks').doc(taskId).update(updateData);
}

Future<String> addSubtask({
  required String taskId,
  required String title,
}) async {
  final trimmedTitle = title.trim();
  if (trimmedTitle.isEmpty) {
    throw ArgumentError('서브태스크 제목을 입력해주세요.');
  }
  final collection = _firestore.collection('tasks').doc(taskId).collection(
        'subtasks',
      );
  final ref = await collection.add({
    'title': trimmedTitle,
    'isDone': false,
    'createdAt': FieldValue.serverTimestamp(),
  });
  return ref.id;
}

Future<List<Subtask>> getSubtasks(String taskId) async {
  final snapshot = await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('subtasks')
      .orderBy('createdAt')
      .get();
  return snapshot.docs.map(Subtask.fromDocument).toList();
}

Future<void> toggleSubtaskDone({
  required String taskId,
  required String subtaskId,
  required bool isDone,
}) async {
  await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('subtasks')
      .doc(subtaskId)
      .update({'isDone': isDone});
}

Future<void> deleteSubtask({
  required String taskId,
  required String subtaskId,
}) async {
  await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('subtasks')
      .doc(subtaskId)
      .delete();
}

Future<List<TaskComment>> getTaskComments(String taskId) async {
  final snapshot = await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('comments')
      .orderBy('createdAt')
      .get();
  return snapshot.docs.map(TaskComment.fromDocument).toList();
}

Future<String> addTaskComment({
  required String taskId,
  required String userId,
  required String content,
}) async {
  final trimmed = content.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError('댓글 내용을 입력해주세요.');
  }
  final ref = await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('comments')
      .add({
    'userId': userId,
    'content': trimmed,
    'createdAt': FieldValue.serverTimestamp(),
  });
  return ref.id;
}

Future<List<TaskActivity>> getTaskActivityLogs(String taskId) async {
  final snapshot = await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('activity')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .get();
  return snapshot.docs.map(TaskActivity.fromDocument).toList();
}

Future<void> addTaskActivityLog({
  required String taskId,
  required String userId,
  required String message,
}) async {
  final trimmed = message.trim();
  if (trimmed.isEmpty) return;
  await _firestore
      .collection('tasks')
      .doc(taskId)
      .collection('activity')
      .add({
    'userId': userId,
    'message': trimmed,
    'createdAt': FieldValue.serverTimestamp(),
  });
}
