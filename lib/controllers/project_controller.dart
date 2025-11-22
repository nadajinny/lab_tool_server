import '../models/project.dart';
import '../services/project_service.dart';

class ProjectLoadResult {
  const ProjectLoadResult({
    required this.projects,
    required this.selectedProjectId,
  });

  final List<Project> projects;
  final String? selectedProjectId;
}

class ProjectController {
  const ProjectController._();

  static Future<ProjectLoadResult> loadProjects({
    required String groupId,
    String? currentSelectedProjectId,
  }) async {
    final projects = await getProjectsForGroup(groupId);
    final selectedId = resolveSelectedProjectId(
      projects: projects,
      currentSelectedProjectId: currentSelectedProjectId,
    );
    return ProjectLoadResult(
      projects: projects,
      selectedProjectId: selectedId,
    );
  }

  static String? resolveSelectedProjectId({
    required List<Project> projects,
    String? currentSelectedProjectId,
  }) {
    if (projects.isEmpty) {
      return null;
    }
    if (currentSelectedProjectId == null) {
      return projects.first.id;
    }
    final exists =
        projects.any((project) => project.id == currentSelectedProjectId);
    return exists ? currentSelectedProjectId : projects.first.id;
  }
}
