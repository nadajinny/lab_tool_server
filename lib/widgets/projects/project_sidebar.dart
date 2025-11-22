import 'package:flutter/material.dart';

import '../../models/project.dart';
import 'project_list_item.dart';

class ProjectSidebar extends StatelessWidget {
  const ProjectSidebar({
    super.key,
    required this.projects,
    required this.selectedProjectId,
    required this.canCreateProject,
    required this.isLoading,
    required this.onSelectProject,
    required this.onCreateProject,
  });

  final List<Project> projects;
  final String? selectedProjectId;
  final bool canCreateProject;
  final bool isLoading;
  final ValueChanged<String> onSelectProject;
  final VoidCallback onCreateProject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: canCreateProject ? onCreateProject : null,
            icon: const Icon(Icons.add),
            label: const Text('새 프로젝트'),
          ),
          const SizedBox(height: 16),
          if (isLoading && projects.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (projects.isEmpty)
            Text(
              '아직 프로젝트가 없습니다.\n새 프로젝트를 생성해보세요.',
              style: theme.textTheme.bodyMedium,
            )
          else
            Column(
              children: [
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                ...projects.map(
                  (project) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ProjectListItem(
                      project: project,
                      isSelected: selectedProjectId == project.id,
                      onTap: () => onSelectProject(project.id),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
