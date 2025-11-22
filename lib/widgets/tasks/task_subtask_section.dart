import 'package:flutter/material.dart';

import '../../controllers/task_subtask_controller.dart';
import 'task_section_header.dart';

class TaskSubtaskSection extends StatelessWidget {
  const TaskSubtaskSection({super.key, required this.controller});

  final TaskSubtaskController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TaskSectionHeader(
              title: '서브태스크',
              isLoading: controller.isLoading,
              onRefresh: controller.loadSubtasks,
            ),
            const SizedBox(height: 4),
            if (controller.isLoading)
              const LinearProgressIndicator()
            else if (controller.subtasks.isEmpty)
              Text('등록된 서브태스크가 없습니다.', style: theme.textTheme.bodyMedium)
            else
              Column(
                children: controller.subtasks.map((subtask) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      value: subtask.isDone,
                      onChanged: (value) async {
                        final success =
                            await controller.toggleSubtask(subtask, value ?? false);
                        if (!success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('서브태스크 상태 변경에 실패했습니다.'),
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                            ),
                          );
                        }
                      },
                    ),
                    title: Text(
                      subtask.title,
                      style: subtask.isDone
                          ? theme.textTheme.bodyMedium?.copyWith(
                              decoration: TextDecoration.lineThrough,
                            )
                          : theme.textTheme.bodyMedium,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '삭제',
                      onPressed: () async {
                        final success = await controller.deleteSubtask(subtask);
                        if (!success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('서브태스크 삭제에 실패했습니다.'),
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                            ),
                          );
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: controller.inputController,
              decoration: const InputDecoration(
                labelText: '새 서브태스크',
                hintText: '체크리스트 항목을 입력하세요.',
              ),
            ),
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                controller.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: controller.isAdding ? null : controller.addSubtask,
                icon: const Icon(Icons.add),
                label: Text(controller.isAdding ? '추가 중...' : '서브태스크 추가'),
              ),
            ),
          ],
        );
      },
    );
  }
}
