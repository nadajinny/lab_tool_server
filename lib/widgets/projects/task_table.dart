import 'package:flutter/material.dart';

import '../../controllers/project_task_controller.dart';
import '../../models/task.dart';

class TaskTable extends StatelessWidget {
  const TaskTable({
    super.key,
    required this.tasks,
    required this.isLoading,
    required this.sortField,
    required this.isSortAscending,
    required this.onTaskSelected,
  });

  final List<Task> tasks;
  final bool isLoading;
  final ProjectTaskSortField sortField;
  final bool isSortAscending;
  final ValueChanged<Task> onTaskSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (isLoading && tasks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (tasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          '조건에 맞는 태스크가 없습니다. 필터를 조정해보세요.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        sortAscending: isSortAscending,
        sortColumnIndex: _sortColumnIndex(sortField),
        headingTextStyle: theme.textTheme.labelLarge,
        dataTextStyle: theme.textTheme.bodyMedium,
        columns: const [
          DataColumn(label: Text('태스크')),
          DataColumn(label: Text('상태')),
          DataColumn(label: Text('담당자')),
          DataColumn(label: Text('마감일')),
          DataColumn(label: SizedBox.shrink()),
        ],
        rows: tasks.map((task) {
          final description = task.description ?? '';
          return DataRow(
            onSelectChanged: (_) => onTaskSelected(task),
            cells: [
              DataCell(
                SizedBox(
                  width: 280,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildPriorityIcon(task.priority, theme),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              task.title,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              DataCell(Text(taskStatusToString(task.status))),
              DataCell(
                Text(
                  (task.assigneeId == null || task.assigneeId!.isEmpty)
                      ? '미지정'
                      : task.assigneeId!,
                ),
              ),
              DataCell(Text(_formatDateOnly(task.dueDate))),
              DataCell(
                IconButton(
                  tooltip: '상세 보기',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () => onTaskSelected(task),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPriorityIcon(TaskPriority priority, ThemeData theme) {
    Color color;
    switch (priority) {
      case TaskPriority.low:
        color = theme.colorScheme.tertiary;
        break;
      case TaskPriority.medium:
        color = theme.colorScheme.primary;
        break;
      case TaskPriority.high:
        color = theme.colorScheme.error;
        break;
    }
    return Icon(Icons.flag, size: 16, color: color);
  }

  int? _sortColumnIndex(ProjectTaskSortField field) {
    switch (field) {
      case ProjectTaskSortField.title:
        return 0;
      case ProjectTaskSortField.status:
        return 1;
      case ProjectTaskSortField.assignee:
        return 2;
      case ProjectTaskSortField.dueDate:
        return 3;
      case ProjectTaskSortField.priority:
        return 0;
    }
  }

  String _formatDateOnly(DateTime? date) {
    if (date == null) return '없음';
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${two(local.month)}.${two(local.day)}';
  }
}
