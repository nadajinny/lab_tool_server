import 'package:flutter/material.dart';

import '../../controllers/task_controller.dart';
import '../../models/task.dart';

class TaskHeader extends StatelessWidget {
  const TaskHeader({super.key, required this.controller});

  final TaskController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = controller.task;
    final bool hasDescription = (task.description ?? '').isNotEmpty;
    final String assigneeLabel = controller.isLoadingHandles
        ? '담당자: 확인 중...'
        : '담당자: ${controller.assigneeHandle ?? '미지정'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Chip(
              label: Text(taskPriorityToString(controller.priority)),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 8),
            Chip(
              label: Text(taskStatusToString(controller.status)),
              visualDensity: VisualDensity.compact,
              backgroundColor: controller.status == TaskStatus.done
                  ? theme.colorScheme.primaryContainer
                  : null,
            ),
          ],
        ),
        if (hasDescription) ...[
          const SizedBox(height: 8),
          Text(
            task.description!,
            style: theme.textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          assigneeLabel,
          style: theme.textTheme.bodySmall,
        ),
        Text(
          '마감일: ${_formatDateOnly(controller.dueDate)}',
          style: theme.textTheme.bodySmall,
        ),
        Text(
          task.createdAt == null
              ? '생성일: 서버 시간 대기중'
              : '생성일: ${_formatTimestamp(task.createdAt)}',
          style: theme.textTheme.bodySmall,
        ),
        Text(
          '생성자: ${controller.creatorHandle ?? '확인 중'}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _formatTimestamp(DateTime? date) {
    if (date == null) return '시간 정보 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }

  String _formatDateOnly(DateTime? date) {
    if (date == null) return '마감일 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)}';
  }
}
