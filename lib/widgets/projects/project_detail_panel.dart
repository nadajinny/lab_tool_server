import 'package:flutter/material.dart';

import '../../controllers/project_task_controller.dart';
import '../../models/project.dart';
import '../../models/project_file.dart';
import '../../models/project_note.dart';
import '../../models/task.dart';
import 'project_overview_section.dart';
import 'task_filter_panel.dart';
import 'task_table.dart';

class ProjectDetailPanel extends StatelessWidget {
  const ProjectDetailPanel({
    super.key,
    required this.project,
    required this.hasAnyProject,
    required this.tasks,
    required this.notes,
    required this.isLoadingNotes,
    required this.notesErrorMessage,
    required this.onCreateNote,
    required this.onDeleteNote,
    required this.files,
    required this.isLoadingFiles,
    required this.isUploadingFile,
    required this.filesErrorMessage,
    required this.onUploadFile,
    required this.onDeleteFile,
    required this.isLoadingTasks,
    required this.taskErrorMessage,
    required this.filterState,
    required this.sortField,
    required this.isSortAscending,
    required this.assigneeFilterController,
    required this.onCreateTask,
    required this.onRefreshTasks,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onDueFilterChanged,
    required this.onSortFieldChanged,
    required this.onToggleSortDirection,
    required this.onResetFilters,
    required this.onTaskSelected,
  });

  final Project? project;
  final bool hasAnyProject;
  final List<Task> tasks;
  final List<ProjectNote> notes;
  final bool isLoadingNotes;
  final String? notesErrorMessage;
  final VoidCallback onCreateNote;
  final ValueChanged<ProjectNote> onDeleteNote;
  final List<ProjectFile> files;
  final bool isLoadingFiles;
  final bool isUploadingFile;
  final String? filesErrorMessage;
  final VoidCallback onUploadFile;
  final ValueChanged<ProjectFile> onDeleteFile;
  final bool isLoadingTasks;
  final String? taskErrorMessage;
  final ProjectTaskFilterState filterState;
  final ProjectTaskSortField sortField;
  final bool isSortAscending;
  final TextEditingController assigneeFilterController;
  final VoidCallback onCreateTask;
  final VoidCallback onRefreshTasks;
  final ValueChanged<TaskStatus?> onStatusChanged;
  final ValueChanged<TaskPriority?> onPriorityChanged;
  final ValueChanged<ProjectTaskDueFilter> onDueFilterChanged;
  final ValueChanged<ProjectTaskSortField> onSortFieldChanged;
  final VoidCallback onToggleSortDirection;
  final VoidCallback onResetFilters;
  final ValueChanged<Task> onTaskSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!hasAnyProject) {
      return _buildPlaceholder(theme, '프로젝트를 생성하면 이 영역에서 태스크를 관리할 수 있습니다.');
    }
    if (project == null) {
      return _buildPlaceholder(theme, '태스크를 조회할 프로젝트를 좌측에서 선택해주세요.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project!.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: isLoadingTasks ? null : onCreateTask,
              icon: const Icon(Icons.add_task),
              label: const Text('새 태스크'),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: '태스크 새로고침',
              onPressed: isLoadingTasks ? null : onRefreshTasks,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ProjectOverviewSection(
          project: project!,
          notes: notes,
          isLoadingNotes: isLoadingNotes,
          notesErrorMessage: notesErrorMessage,
          onAddNote: onCreateNote,
          onDeleteNote: onDeleteNote,
          files: files,
          isLoadingFiles: isLoadingFiles,
          isUploadingFile: isUploadingFile,
          filesErrorMessage: filesErrorMessage,
          onUploadFile: onUploadFile,
          onDeleteFile: onDeleteFile,
        ),
        const SizedBox(height: 24),
        TaskFilterPanel(
          filterState: filterState,
          sortField: sortField,
          isSortAscending: isSortAscending,
          onStatusChanged: onStatusChanged,
          onPriorityChanged: onPriorityChanged,
          onDueFilterChanged: onDueFilterChanged,
          onSortFieldChanged: onSortFieldChanged,
          onToggleSortDirection: onToggleSortDirection,
          onResetFilters: onResetFilters,
          assigneeFilterController: assigneeFilterController,
        ),
        const SizedBox(height: 12),
        if (taskErrorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              taskErrorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        if (isLoadingTasks && tasks.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        TaskTable(
          tasks: tasks,
          isLoading: isLoadingTasks,
          sortField: sortField,
          isSortAscending: isSortAscending,
          onTaskSelected: onTaskSelected,
        ),
      ],
    );
  }

  Widget _buildPlaceholder(ThemeData theme, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}
