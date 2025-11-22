import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/project_controller.dart';
import '../controllers/project_task_controller.dart';
import '../models/group.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../services/project_service.dart';
import '../services/task_service.dart';
import '../state/auth_store.dart';
import '../state/group_store.dart';
import '../widgets/group_scoped_widgets.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/projects/create_project_dialog.dart';
import '../widgets/projects/create_task_dialog.dart';
import '../widgets/projects/project_detail_panel.dart';
import '../widgets/projects/project_sidebar.dart';
import 'task_detail_page.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: '프로젝트',
            subtitle: '현재 선택된 그룹 기준으로 프로젝트를 생성하고 태스크를 관리합니다.',
          ),
          const SizedBox(height: 20),
          const PageSection(
            title: '현재 작업 공간',
            description: '프로젝트는 현재 선택된 그룹으로만 생성됩니다.',
            child: CurrentWorkspaceBanner(useCard: false),
          ),
          const SizedBox(height: 20),
          _ProjectsBody(),
        ],
      ),
    );
  }
}

class _ProjectsBody extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final groups = groupStore.groups;
    final Group? currentGroup = groupStore.currentGroup;
    final bool viewingAll = groupStore.currentGroupId == null;
    final bool showInitialLoader = groupStore.isFetching && groups.isEmpty;

    if (showInitialLoader) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (groups.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '아직 참여 중인 그룹이 없습니다.\n먼저 그룹을 생성하거나 초대를 받아 프로젝트를 만들어보세요.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!viewingAll && currentGroup == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('현재 작업 그룹을 선택하면 프로젝트 목록이 표시됩니다.'),
        ),
      );
    }

    final Iterable<Group> targetGroups =
        viewingAll ? groups : <Group>[currentGroup!];

    return Column(
      children: targetGroups
          .map(
            (group) => Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: ProjectsForGroup(group: group),
            ),
          )
          .toList(),
    );
  }
}

class ProjectsForGroup extends StatefulWidget {
  const ProjectsForGroup({super.key, required this.group});

  final Group group;

  @override
  State<ProjectsForGroup> createState() => _ProjectsForGroupState();
}

class _ProjectsForGroupState extends State<ProjectsForGroup> {
  final TextEditingController _assigneeFilterController = TextEditingController();

  List<Project> _projects = const <Project>[];
  List<Task> _tasks = const <Task>[];
  String? _selectedProjectId;
  bool _isFetching = false;
  bool _isLoadingTasks = false;
  String? _errorMessage;
  String? _taskErrorMessage;
  ProjectTaskFilterState _taskFilters = const ProjectTaskFilterState();
  ProjectTaskSortField _taskSortField = ProjectTaskSortField.dueDate;
  bool _isTaskSortAscending = true;

  @override
  void initState() {
    super.initState();
    _assigneeFilterController.addListener(() {
      final query = _assigneeFilterController.text.trim();
      setState(() {
        _taskFilters = _taskFilters.copyWith(assigneeQuery: query);
      });
    });
    _loadProjects();
  }

  @override
  void didUpdateWidget(covariant ProjectsForGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.id != widget.group.id) {
      setState(() {
        _projects = const <Project>[];
        _tasks = const <Task>[];
        _selectedProjectId = null;
      });
      _loadProjects();
    }
  }

  @override
  void dispose() {
    _assigneeFilterController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() {
      _isFetching = true;
      _errorMessage = null;
    });
    try {
      final result = await ProjectController.loadProjects(
        groupId: widget.group.id,
        currentSelectedProjectId: _selectedProjectId,
      );
      if (!mounted) return;
      setState(() {
        _projects = result.projects;
        _selectedProjectId = result.selectedProjectId;
      });
      if (result.selectedProjectId != null) {
        await _loadTasksForProject(result.selectedProjectId!);
      } else {
        setState(() {
          _tasks = const <Task>[];
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to fetch projects: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _errorMessage = '프로젝트 목록을 불러오지 못했습니다. 잠시 후 다시 시도해주세요.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isFetching = false;
        });
      }
    }
  }

  Future<String?> _createProject({
    required String name,
    String? description,
  }) async {
    final groupStore = context.read<GroupStore>();
    if (!groupStore.canManageGroup(widget.group.id)) {
      return '그룹 owner만 새 프로젝트를 생성할 수 있습니다.';
    }
    final authStore = context.read<AuthStore>();
    final String? userId = authStore.user?.uid;
    if (userId == null) {
      return '로그인 후 프로젝트를 만들 수 있습니다.';
    }

    try {
      await createProject(
        groupId: widget.group.id,
        name: name,
        description: description ?? '',
        currentUserId: userId,
      );
      if (!mounted) return '화면 상태가 유효하지 않습니다.';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('새 프로젝트가 생성되었습니다.')),
      );
      await _loadProjects();
      return null;
    } catch (error, stackTrace) {
      debugPrint('Failed to create project: $error\n$stackTrace');
      return '프로젝트 생성에 실패했습니다. 잠시 후 다시 시도해주세요.';
    }
  }

  Future<void> _showCreateProjectDialog() async {
    final groupStore = context.read<GroupStore>();
    if (!groupStore.canManageGroup(widget.group.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Owner 권한이 있는 사용자만 프로젝트를 생성할 수 있습니다.')),
      );
      return;
    }
    await showCreateProjectDialog(
      context: context,
      onSubmit: ({required String name, String? description}) {
        return _createProject(name: name, description: description);
      },
    );
  }

  void _selectProject(String projectId) {
    if (_selectedProjectId == projectId) return;
    setState(() {
      _selectedProjectId = projectId;
      _tasks = const <Task>[];
    });
    _loadTasksForProject(projectId);
  }

  Future<void> _loadTasksForProject(String projectId) async {
    setState(() {
      _isLoadingTasks = true;
      _taskErrorMessage = null;
    });
    try {
      final tasks = await ProjectTaskController.loadTasks(projectId);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to fetch tasks: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _taskErrorMessage = '태스크 목록을 불러오지 못했습니다. 잠시 후 다시 시도해주세요.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTasks = false;
        });
      }
    }
  }

  Future<String?> _createTask({
    required String title,
    String? description,
    String? assigneeId,
    required TaskStatus status,
    required TaskPriority priority,
    DateTime? dueDate,
  }) async {
    final String? projectId = _selectedProjectId;
    if (projectId == null) {
      return '태스크를 생성할 프로젝트를 먼저 선택해주세요.';
    }
    if (title.trim().isEmpty) {
      return '태스크 제목을 입력해주세요.';
    }
    final authStore = context.read<AuthStore>();
    final String? userId = authStore.user?.uid;
    if (userId == null) {
      return '로그인 후 태스크를 만들 수 있습니다.';
    }

    try {
      await createTask(
        projectId: projectId,
        title: title,
        description: description?.isEmpty ?? true ? null : description,
        assigneeId: assigneeId?.isEmpty ?? true ? null : assigneeId,
        dueDate: dueDate,
        status: status,
        priority: priority,
        currentUserId: userId,
      );
      if (!mounted) return '화면 상태가 유효하지 않습니다.';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('새 태스크가 생성되었습니다.')),
      );
      await _loadTasksForProject(projectId);
      return null;
    } catch (error, stackTrace) {
      debugPrint('Failed to create task: $error\n$stackTrace');
      return '태스크 생성에 실패했습니다. 잠시 후 다시 시도해주세요.';
    }
  }

  Future<void> _showCreateTaskDialog() async {
    final String? projectId = _selectedProjectId;
    if (projectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 태스크를 추가할 프로젝트를 선택해주세요.')),
      );
      return;
    }
    await showCreateTaskDialog(
      context: context,
      onSubmit: ({
        required String title,
        String? description,
        String? assigneeId,
        required TaskStatus status,
        required TaskPriority priority,
        DateTime? dueDate,
      }) {
        return _createTask(
          title: title,
          description: description,
          assigneeId: assigneeId,
          status: status,
          priority: priority,
          dueDate: dueDate,
        );
      },
    );
  }

  void _openTaskPage(Task task) {
    final selectedProjectId = _selectedProjectId;
    if (selectedProjectId == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskDetailPage(
          task: task,
          onTaskUpdated: () => _loadTasksForProject(selectedProjectId),
        ),
      ),
    );
  }

  List<Task> _visibleTasks() {
    return ProjectTaskController.visibleTasks(
      tasks: _tasks,
      filters: _taskFilters,
      sortField: _taskSortField,
      isAscending: _isTaskSortAscending,
    );
  }

  void _resetTaskFilters() {
    _assigneeFilterController.clear();
    setState(() {
      _taskFilters = const ProjectTaskFilterState();
    });
  }

  Project? get _selectedProject {
    final String? selectedId = _selectedProjectId;
    if (selectedId == null) return null;
    for (final project in _projects) {
      if (project.id == selectedId) {
        return project;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groupStore = context.watch<GroupStore>();
    final Role? membershipRole = groupStore.roleForGroup(widget.group.id);
    final bool canManageProjects = groupStore.canManageGroup(widget.group.id);
    final Project? selectedProject = _selectedProject;
    final List<Task> visibleTasks = _visibleTasks();
    final bool hasProjects = _projects.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.group.name} 그룹 프로젝트',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: '목록 새로고침',
                  onPressed: _isFetching ? null : _loadProjects,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '내 역할: ${membershipRole == null ? '확인 중' : membershipRole == Role.owner ? 'Owner' : 'Member'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (!canManageProjects)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Owner 권한이 있는 사용자만 새 프로젝트를 만들 수 있습니다.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProjectSidebar(
                  projects: _projects,
                  selectedProjectId: _selectedProjectId,
                  canCreateProject: canManageProjects && !_isFetching,
                  isLoading: _isFetching,
                  onSelectProject: _selectProject,
                  onCreateProject: _showCreateProjectDialog,
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: ProjectDetailPanel(
                    project: selectedProject,
                    hasAnyProject: hasProjects,
                    tasks: visibleTasks,
                    isLoadingTasks: _isLoadingTasks,
                    taskErrorMessage: _taskErrorMessage,
                    filterState: _taskFilters,
                    sortField: _taskSortField,
                    isSortAscending: _isTaskSortAscending,
                    assigneeFilterController: _assigneeFilterController,
                    onCreateTask: _showCreateTaskDialog,
                    onRefreshTasks: () {
                      final selectedId = _selectedProjectId;
                      if (selectedId != null) {
                        _loadTasksForProject(selectedId);
                      }
                    },
                    onStatusChanged: (value) {
                      setState(() {
                        if (value == null) {
                          _taskFilters = _taskFilters.copyWith(clearStatus: true);
                        } else {
                          _taskFilters = _taskFilters.copyWith(status: value);
                        }
                      });
                    },
                    onPriorityChanged: (value) {
                      setState(() {
                        if (value == null) {
                          _taskFilters = _taskFilters.copyWith(clearPriority: true);
                        } else {
                          _taskFilters = _taskFilters.copyWith(priority: value);
                        }
                      });
                    },
                    onDueFilterChanged: (value) {
                      setState(() {
                        _taskFilters = _taskFilters.copyWith(dueFilter: value);
                      });
                    },
                    onSortFieldChanged: (value) {
                      setState(() {
                        _taskSortField = value;
                      });
                    },
                    onToggleSortDirection: () {
                      setState(() {
                        _isTaskSortAscending = !_isTaskSortAscending;
                      });
                    },
                    onResetFilters: _resetTaskFilters,
                    onTaskSelected: _openTaskPage,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
