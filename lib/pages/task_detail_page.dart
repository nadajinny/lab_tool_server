import 'package:flutter/material.dart';

import '../models/task.dart';
import '../widgets/tasks/task_detail_panel.dart';

class TaskDetailPage extends StatelessWidget {
  const TaskDetailPage({
    super.key,
    required this.task,
    this.onTaskUpdated,
  });

  final Task task;
  final VoidCallback? onTaskUpdated;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(task.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: TaskDetailPanel(
          task: task,
          onTaskUpdated: onTaskUpdated,
        ),
      ),
    );
  }
}
