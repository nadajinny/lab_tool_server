import '../models/task.dart';
import '../services/task_service.dart';

enum ProjectTaskDueFilter {
  all,
  noDueDate,
  hasDueDate,
  overdue,
  dueNext7Days,
}

enum ProjectTaskSortField {
  title,
  status,
  priority,
  assignee,
  dueDate,
}

class ProjectTaskFilterState {
  const ProjectTaskFilterState({
    this.status,
    this.priority,
    this.dueFilter = ProjectTaskDueFilter.all,
    this.assigneeQuery = '',
  });

  final TaskStatus? status;
  final TaskPriority? priority;
  final ProjectTaskDueFilter dueFilter;
  final String assigneeQuery;

  ProjectTaskFilterState copyWith({
    TaskStatus? status,
    bool clearStatus = false,
    TaskPriority? priority,
    bool clearPriority = false,
    ProjectTaskDueFilter? dueFilter,
    String? assigneeQuery,
  }) {
    return ProjectTaskFilterState(
      status: clearStatus ? null : (status ?? this.status),
      priority: clearPriority ? null : (priority ?? this.priority),
      dueFilter: dueFilter ?? this.dueFilter,
      assigneeQuery: assigneeQuery ?? this.assigneeQuery,
    );
  }

  bool get hasActiveFilters {
    return status != null ||
        priority != null ||
        dueFilter != ProjectTaskDueFilter.all ||
        assigneeQuery.trim().isNotEmpty;
  }
}

class ProjectTaskController {
  const ProjectTaskController._();

  static Future<List<Task>> loadTasks(String projectId) {
    return getTasksForProject(projectId);
  }

  static List<Task> visibleTasks({
    required List<Task> tasks,
    required ProjectTaskFilterState filters,
    required ProjectTaskSortField sortField,
    required bool isAscending,
  }) {
    final filtered = _applyFilters(tasks, filters);
    filtered.sort((a, b) {
      final result = _compareTasks(a, b, sortField);
      return isAscending ? result : -result;
    });
    return filtered;
  }

  static List<Task> _applyFilters(
    List<Task> tasks,
    ProjectTaskFilterState filters,
  ) {
    final query = filters.assigneeQuery.trim().toLowerCase();
    return tasks.where((task) {
      if (filters.status != null && task.status != filters.status) {
        return false;
      }
      if (filters.priority != null && task.priority != filters.priority) {
        return false;
      }
      if (query.isNotEmpty) {
        final assignee = (task.assigneeId ?? '').toLowerCase();
        if (!assignee.contains(query)) {
          return false;
        }
      }
      if (!_matchesDueFilter(task.dueDate, filters.dueFilter)) {
        return false;
      }
      return true;
    }).toList();
  }

  static bool _matchesDueFilter(DateTime? dueDate, ProjectTaskDueFilter filter) {
    switch (filter) {
      case ProjectTaskDueFilter.all:
        return true;
      case ProjectTaskDueFilter.noDueDate:
        return dueDate == null;
      case ProjectTaskDueFilter.hasDueDate:
        return dueDate != null;
      case ProjectTaskDueFilter.overdue:
        if (dueDate == null) return false;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        return dueDate.isBefore(today);
      case ProjectTaskDueFilter.dueNext7Days:
        if (dueDate == null) return false;
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final end = today.add(const Duration(days: 7));
        return !dueDate.isBefore(today) && dueDate.isBefore(end);
    }
  }

  static int _compareTasks(
    Task a,
    Task b,
    ProjectTaskSortField field,
  ) {
    int result;
    switch (field) {
      case ProjectTaskSortField.title:
        result = a.title.toLowerCase().compareTo(b.title.toLowerCase());
        break;
      case ProjectTaskSortField.status:
        result = a.status.index.compareTo(b.status.index);
        break;
      case ProjectTaskSortField.priority:
        result = a.priority.index.compareTo(b.priority.index);
        break;
      case ProjectTaskSortField.assignee:
        result = _compareAssignee(a.assigneeId, b.assigneeId);
        break;
      case ProjectTaskSortField.dueDate:
        result = _compareNullableDates(a.dueDate, b.dueDate);
        break;
    }
    if (result == 0) {
      result = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    }
    return result;
  }

  static int _compareNullableDates(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return a.compareTo(b);
  }

  static int _compareAssignee(String? a, String? b) {
    final normalizedA = (a ?? '').trim().toLowerCase();
    final normalizedB = (b ?? '').trim().toLowerCase();
    if (normalizedA.isEmpty && normalizedB.isEmpty) return 0;
    if (normalizedA.isEmpty) return 1;
    if (normalizedB.isEmpty) return -1;
    return normalizedA.compareTo(normalizedB);
  }
}
