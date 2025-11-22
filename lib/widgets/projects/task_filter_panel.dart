import 'package:flutter/material.dart';

import '../../controllers/project_task_controller.dart';
import '../../models/task.dart';

class TaskFilterPanel extends StatelessWidget {
  const TaskFilterPanel({
    super.key,
    required this.filterState,
    required this.sortField,
    required this.isSortAscending,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onDueFilterChanged,
    required this.onSortFieldChanged,
    required this.onToggleSortDirection,
    required this.onResetFilters,
    required this.assigneeFilterController,
  });

  final ProjectTaskFilterState filterState;
  final ProjectTaskSortField sortField;
  final bool isSortAscending;
  final ValueChanged<TaskStatus?> onStatusChanged;
  final ValueChanged<TaskPriority?> onPriorityChanged;
  final ValueChanged<ProjectTaskDueFilter> onDueFilterChanged;
  final ValueChanged<ProjectTaskSortField> onSortFieldChanged;
  final VoidCallback onToggleSortDirection;
  final VoidCallback onResetFilters;
  final TextEditingController assigneeFilterController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.symmetric(vertical: 8),
      initiallyExpanded: false,
      title: Text(
        '필터 및 정렬',
        style: theme.textTheme.titleSmall,
      ),
      subtitle: filterState.hasActiveFilters
          ? Text(
              '필터 적용 중',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            )
          : null,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildDropdownField<TaskStatus?>(
                  label: '상태 필터',
                  value: filterState.status,
                  items: [
                    const DropdownMenuItem<TaskStatus?>(
                      value: null,
                      child: Text('전체 상태'),
                    ),
                    ...TaskStatus.values.map(
                      (status) => DropdownMenuItem<TaskStatus?>(
                        value: status,
                        child: Text(taskStatusToString(status)),
                      ),
                    ),
                  ],
                  onChanged: onStatusChanged,
                ),
                _buildDropdownField<TaskPriority?>(
                  label: '우선순위 필터',
                  value: filterState.priority,
                  items: [
                    const DropdownMenuItem<TaskPriority?>(
                      value: null,
                      child: Text('전체 우선순위'),
                    ),
                    ...TaskPriority.values.map(
                      (priority) => DropdownMenuItem<TaskPriority?>(
                        value: priority,
                        child: Text(taskPriorityToString(priority)),
                      ),
                    ),
                  ],
                  onChanged: onPriorityChanged,
                ),
                _buildDropdownField<ProjectTaskDueFilter>(
                  label: '마감일 필터',
                  value: filterState.dueFilter,
                  items: ProjectTaskDueFilter.values
                      .map(
                        (filter) => DropdownMenuItem<ProjectTaskDueFilter>(
                          value: filter,
                          child: Text(_dueFilterLabel(filter)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onDueFilterChanged(value);
                    }
                  },
                ),
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: assigneeFilterController,
                    decoration: const InputDecoration(
                      labelText: '담당자 검색',
                      hintText: 'UID 일부 입력',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildDropdownField<ProjectTaskSortField>(
                  label: '정렬 기준',
                  width: 220,
                  value: sortField,
                  items: ProjectTaskSortField.values
                      .map(
                        (field) => DropdownMenuItem<ProjectTaskSortField>(
                          value: field,
                          child: Text(_sortFieldLabel(field)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onSortFieldChanged(value);
                    }
                  },
                ),
                FilledButton.tonalIcon(
                  onPressed: onToggleSortDirection,
                  icon: Icon(
                    isSortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                  ),
                  label: Text(isSortAscending ? '오름차순' : '내림차순'),
                ),
                TextButton.icon(
                  onPressed: filterState.hasActiveFilters ? onResetFilters : null,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('필터 초기화'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    double width = 200,
  }) {
    return SizedBox(
      width: width,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  String _dueFilterLabel(ProjectTaskDueFilter filter) {
    switch (filter) {
      case ProjectTaskDueFilter.all:
        return '전체 마감일';
      case ProjectTaskDueFilter.noDueDate:
        return '마감일 없음';
      case ProjectTaskDueFilter.hasDueDate:
        return '마감일 있음';
      case ProjectTaskDueFilter.overdue:
        return '기한 지남';
      case ProjectTaskDueFilter.dueNext7Days:
        return '7일 이내 마감';
    }
  }

  String _sortFieldLabel(ProjectTaskSortField field) {
    switch (field) {
      case ProjectTaskSortField.title:
        return '제목 순';
      case ProjectTaskSortField.status:
        return '상태 순';
      case ProjectTaskSortField.priority:
        return '우선순위 순';
      case ProjectTaskSortField.assignee:
        return '담당자 순';
      case ProjectTaskSortField.dueDate:
        return '마감일 순';
    }
  }
}
