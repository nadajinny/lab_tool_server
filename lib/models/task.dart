import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskStatus {
  todo('TODO'),
  doing('DOING'),
  done('DONE');

  const TaskStatus(this.value);
  final String value;
}

TaskStatus taskStatusFromString(String? value) {
  if (value == null) return TaskStatus.todo;
  return TaskStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => TaskStatus.todo,
  );
}

String taskStatusToString(TaskStatus status) => status.value;

enum TaskPriority {
  low('LOW'),
  medium('MEDIUM'),
  high('HIGH');

  const TaskPriority(this.value);
  final String value;
}

TaskPriority taskPriorityFromString(String? value) {
  if (value == null) return TaskPriority.medium;
  return TaskPriority.values.firstWhere(
    (priority) => priority.value == value,
    orElse: () => TaskPriority.medium,
  );
}

String taskPriorityToString(TaskPriority priority) => priority.value;

class Task {
  const Task({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.assigneeId,
    required this.dueDate,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.createdBy,
  });

  final String id;
  final String projectId;
  final String title;
  final String? description;
  final String? assigneeId;
  final DateTime? dueDate;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? createdAt;
  final String createdBy;

  factory Task.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('태스크 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? dueTimestamp = data['dueDate'] as Timestamp?;
    final Timestamp? createdTimestamp = data['createdAt'] as Timestamp?;

    return Task(
      id: doc.id,
      projectId: data['projectId'] as String? ?? '',
      title: data['title'] as String? ?? '제목 없음',
      description: data['description'] as String?,
      assigneeId: data['assigneeId'] as String?,
      dueDate: dueTimestamp?.toDate(),
      status: taskStatusFromString(data['status'] as String?),
      priority: taskPriorityFromString(data['priority'] as String?),
      createdAt: createdTimestamp?.toDate(),
      createdBy: data['createdBy'] as String? ?? '',
    );
  }
}

class Subtask {
  const Subtask({
    required this.id,
    required this.title,
    required this.isDone,
    required this.createdAt,
  });

  final String id;
  final String title;
  final bool isDone;
  final DateTime? createdAt;

  factory Subtask.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('서브태스크 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? timestamp = data['createdAt'] as Timestamp?;
    return Subtask(
      id: doc.id,
      title: data['title'] as String? ?? '',
      isDone: data['isDone'] as bool? ?? false,
      createdAt: timestamp?.toDate(),
    );
  }
}

class TaskComment {
  const TaskComment({
    required this.id,
    required this.userId,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String content;
  final DateTime? createdAt;

  factory TaskComment.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw StateError('댓글 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? timestamp = data['createdAt'] as Timestamp?;
    return TaskComment(
      id: doc.id,
      userId: data['userId'] as String? ?? 'unknown',
      content: data['content'] as String? ?? '',
      createdAt: timestamp?.toDate(),
    );
  }
}

class TaskActivity {
  const TaskActivity({
    required this.id,
    required this.userId,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String message;
  final DateTime? createdAt;

  factory TaskActivity.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) {
      throw StateError('활동 로그 문서가 비어 있습니다. (id: ${doc.id})');
    }
    final Timestamp? timestamp = data['createdAt'] as Timestamp?;
    return TaskActivity(
      id: doc.id,
      userId: data['userId'] as String? ?? 'unknown',
      message: data['message'] as String? ?? '',
      createdAt: timestamp?.toDate(),
    );
  }
}
