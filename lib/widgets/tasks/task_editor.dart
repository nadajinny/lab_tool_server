import 'package:flutter/material.dart';

import '../../controllers/task_controller.dart';
import '../../models/task.dart';

class TaskEditor extends StatelessWidget {
  const TaskEditor({super.key, required this.controller});

  final TaskController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('태스크 정보 수정', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 200,
                  child: _buildDropdown<TaskStatus>(
                    label: '상태',
                    value: controller.status,
                    items: TaskStatus.values
                        .map(
                          (status) => DropdownMenuItem<TaskStatus>(
                            value: status,
                            child: Text(taskStatusToString(status)),
                          ),
                        )
                        .toList(),
                    onChanged: controller.isUpdating
                        ? null
                        : (value) {
                            if (value != null) {
                              controller.changeStatus(value);
                            }
                          },
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: _buildDropdown<TaskPriority>(
                    label: '우선순위',
                    value: controller.priority,
                    items: TaskPriority.values
                        .map(
                          (priority) => DropdownMenuItem<TaskPriority>(
                            value: priority,
                            child: Text(taskPriorityToString(priority)),
                          ),
                        )
                        .toList(),
                    onChanged: controller.isUpdating
                        ? null
                        : (value) {
                            if (value != null) {
                              controller.changePriority(value);
                            }
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.assigneeController,
                    decoration: const InputDecoration(
                      labelText: '담당자 핸들',
                      hintText: '예: teammate#12345',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: controller.isUpdating
                      ? null
                      : () =>
                          controller.saveAssigneeHandle(controller.assigneeController.text),
                  icon: const Icon(Icons.save),
                  label: const Text('저장'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: '담당자 해제',
                  onPressed:
                      controller.isUpdating ? null : controller.clearAssignee,
                  icon: const Icon(Icons.clear),
                ),
              ],
            ),
            if (controller.assigneeError != null) ...[
              const SizedBox(height: 8),
              Text(
                controller.assigneeError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '현재 마감일: ${_formatDateOnly(controller.dueDate)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: controller.isUpdating
                      ? null
                      : () => _pickDueDate(context),
                  icon: const Icon(Icons.event),
                  label: const Text('마감일 변경'),
                ),
                IconButton(
                  tooltip: '마감일 제거',
                  onPressed: controller.isUpdating
                      ? null
                      : () => controller.updateDueDate(null),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            if (controller.taskUpdateError != null) ...[
              const SizedBox(height: 8),
              Text(
                controller.taskUpdateError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (controller.isUpdating)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    ValueChanged<T?>? onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Future<void> _pickDueDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final controller = this.controller;
    final DateTime initial = controller.dueDate ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      await controller.updateDueDate(picked);
    }
  }

  String _formatDateOnly(DateTime? date) {
    if (date == null) return '마감일 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)}';
  }
}
