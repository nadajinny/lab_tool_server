import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/task_controller.dart';
import '../../models/task.dart';
import '../../state/auth_store.dart';
import 'task_activity_section.dart';
import 'task_comment_section.dart';
import 'task_editor.dart';
import 'task_header.dart';
import 'task_subtask_section.dart';

class TaskDetailPanel extends StatelessWidget {
  const TaskDetailPanel({super.key, required this.task, this.onTaskUpdated});

  final Task task;
  final VoidCallback? onTaskUpdated;

  @override
  Widget build(BuildContext context) {
    final authStore = context.read<AuthStore>();
    return ChangeNotifierProvider<TaskController>(
      create: (_) => TaskController(
        task: task,
        authStore: authStore,
        onTaskUpdated: onTaskUpdated,
      ),
      child: const _TaskDetailPanelContents(),
    );
  }
}

class _TaskDetailPanelContents extends StatelessWidget {
  const _TaskDetailPanelContents();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TaskController>();
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TaskHeader(controller: controller),
            const SizedBox(height: 16),
            TaskEditor(controller: controller),
            const SizedBox(height: 16),
            const Divider(),
            TaskSubtaskSection(controller: controller.subtasks),
            const SizedBox(height: 16),
            const Divider(),
            TaskCommentSection(controller: controller.comments),
            const SizedBox(height: 16),
            const Divider(),
            TaskActivitySection(controller: controller.activity),
          ],
        ),
      ),
    );
  }
}
