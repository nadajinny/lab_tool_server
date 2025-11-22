import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/group.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../services/project_service.dart';
import '../services/task_service.dart';
import '../state/auth_store.dart';
import '../state/group_store.dart';
import '../widgets/page_scaffold.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<_AssignedTask> _assignedTasks = const <_AssignedTask>[];
  Map<String, List<Subtask>> _subtasks = const <String, List<Subtask>>{};
  List<_DashboardNotification> _notifications = const <_DashboardNotification>[];
  late final GroupStore _groupStore;
  String? _lastObservedGroupId;
  int _lastObservedGroupsSignature = 0;
  Map<DateTime, List<_AssignedTask>> _tasksByDay =
      const <DateTime, List<_AssignedTask>>{};
  List<_AssignedTask> _undatedTasks = const <_AssignedTask>[];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _groupStore = context.read<GroupStore>();
    _lastObservedGroupId = _groupStore.currentGroupId;
    _lastObservedGroupsSignature = _computeGroupsSignature(_groupStore.groups);
    _groupStore.addListener(_handleGroupStoreChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDashboardData());
  }

  @override
  void dispose() {
    _groupStore.removeListener(_handleGroupStoreChanged);
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    final authStore = context.read<AuthStore>();
    final groupStore = _groupStore;
    final String? userId = authStore.user?.uid;
    final String? userHandle = authStore.profile?.handle;

    if (userId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = '로그인 후 대시보드를 확인할 수 있습니다.';
      });
      return;
    }

    final List<Group> groups = groupStore.groups;
    if (groups.isEmpty) {
      setState(() {
        _isLoading = false;
        _assignedTasks = const <_AssignedTask>[];
        _notifications = const <_DashboardNotification>[];
        _subtasks = const <String, List<Subtask>>{};
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final String? selectedGroupId = groupStore.currentGroupId;
      final Iterable<Group> targetGroups = selectedGroupId == null
          ? groups
          : groups.where((group) => group.id == selectedGroupId);
      if (targetGroups.isEmpty) {
        setState(() {
          _assignedTasks = const <_AssignedTask>[];
          _notifications = const <_DashboardNotification>[];
          _subtasks = const <String, List<Subtask>>{};
          _isLoading = false;
        });
        return;
      }

      final List<_AssignedTask> collectedTasks = <_AssignedTask>[];
      final List<_DashboardNotification> collectedNotifications =
          <_DashboardNotification>[];

      for (final group in targetGroups) {
        final projects = await getProjectsForGroup(group.id);
        for (final project in projects) {
          final tasks = await getTasksForProject(project.id);
          for (final task in tasks) {
            bool isMyTask = false;
            final String? assignee = task.assigneeId;
            if (assignee != null && assignee.isNotEmpty) {
              if (assignee == userId) {
                isMyTask = true;
              } else if (userHandle != null && assignee == userHandle) {
                isMyTask = true;
              }
            }
            if (isMyTask) {
              collectedTasks.add(
                _AssignedTask(group: group, project: project, task: task),
              );
            }
            if (isMyTask || task.createdBy == userId) {
              collectedNotifications.add(
                _DashboardNotification(
                  id: 'task-${task.id}',
                  title: task.title,
                  description: isMyTask
                      ? '나에게 배정된 태스크가 업데이트되었습니다.'
                      : '내가 생성한 태스크에 변경이 있습니다.',
                  groupName: group.name,
                  projectName: project.name,
                  timestamp: task.createdAt,
                  type: NotificationType.task,
                  groupId: group.id,
                  projectId: project.id,
                  taskId: task.id,
                ),
              );
            }
          }
          if (project.createdAt != null) {
            collectedNotifications.add(
              _DashboardNotification(
                id: 'project-${project.id}',
                title: project.name,
                description: '프로젝트가 생성되었습니다.',
                groupName: group.name,
                projectName: project.name,
                timestamp: project.createdAt,
                type: NotificationType.project,
                groupId: group.id,
                projectId: project.id,
              ),
            );
          }
        }
      }

      collectedTasks.sort((a, b) {
        final DateTime? dueA = a.task.dueDate;
        final DateTime? dueB = b.task.dueDate;
        if (dueA == null && dueB == null) return 0;
        if (dueA == null) return 1;
        if (dueB == null) return -1;
        return dueA.compareTo(dueB);
      });

      collectedNotifications.sort((a, b) {
        final DateTime timeA = a.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime timeB = b.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
        return timeB.compareTo(timeA);
      });

      final Map<String, List<Subtask>> subtaskMap =
          <String, List<Subtask>>{};
      final Map<DateTime, List<_AssignedTask>> calendarMap =
          <DateTime, List<_AssignedTask>>{};
      final List<_AssignedTask> undatedTasks = <_AssignedTask>[];
      for (final assigned in collectedTasks) {
        final subtasks = await getSubtasks(assigned.task.id);
        subtaskMap[assigned.task.id] = subtasks;
        final DateTime? dueDate = assigned.task.dueDate;
        if (dueDate == null) {
          undatedTasks.add(assigned);
        } else {
          final DateTime normalized = _normalizeDay(dueDate.toLocal());
          calendarMap.putIfAbsent(normalized, () => <_AssignedTask>[]).add(assigned);
        }
      }

      final DateTime? resolvedSelectedDay = _resolveNextSelectedDay(calendarMap.keys);

      if (!mounted) return;
      setState(() {
        _assignedTasks = collectedTasks;
        _notifications = collectedNotifications.take(12).toList();
        _subtasks = subtaskMap;
        _tasksByDay = calendarMap;
        _undatedTasks = undatedTasks;
        _selectedDay = resolvedSelectedDay;
        _focusedDay = resolvedSelectedDay ?? _normalizeDay(DateTime.now());
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to load dashboard data: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _errorMessage = '대시보드 데이터를 불러오지 못했습니다. 잠시 후 다시 시도해주세요.';
        _isLoading = false;
      });
    }
  }

  void _handleGroupStoreChanged() {
    if (!mounted) return;
    final String? nextGroupId = _groupStore.currentGroupId;
    final int nextSignature = _computeGroupsSignature(_groupStore.groups);
    if (nextGroupId == _lastObservedGroupId &&
        nextSignature == _lastObservedGroupsSignature) {
      return;
    }
    _lastObservedGroupId = nextGroupId;
    _lastObservedGroupsSignature = nextSignature;
    _loadDashboardData();
  }

  int _computeGroupsSignature(List<Group> groups) {
    return Object.hashAll(groups.map((group) => group.id));
  }

  DateTime _normalizeDay(DateTime date) => DateTime(date.year, date.month, date.day);

  DateTime? _resolveNextSelectedDay(Iterable<DateTime> days) {
    if (days.isEmpty) return null;
    final List<DateTime> sortedDays = days.toList()..sort();
    final DateTime? currentSelection = _selectedDay;
    if (currentSelection != null) {
      for (final day in sortedDays) {
        if (isSameDay(day, currentSelection)) {
          return day;
        }
      }
    }
    final DateTime today = _normalizeDay(DateTime.now());
    for (final day in sortedDays) {
      if (!day.isBefore(today)) return day;
    }
    return sortedDays.last;
  }

  List<_AssignedTask> _getTasksForDay(DateTime day) {
    return _tasksByDay[_normalizeDay(day)] ?? const <_AssignedTask>[];
  }

  String _formatDayLabel(DateTime day) {
    final DateTime normalized = _normalizeDay(day);
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    const List<String> weekdayLabels = ['월', '화', '수', '목', '금', '토', '일'];
    final String weekdayLabel = weekdayLabels[(normalized.weekday - 1) % 7];
    return '${normalized.year}.${twoDigits(normalized.month)}.${twoDigits(normalized.day)} ($weekdayLabel)';
  }

  Future<void> _refreshSubtasks(String taskId) async {
    final subtasks = await getSubtasks(taskId);
    if (!mounted) return;
    setState(() {
      _subtasks = {..._subtasks, taskId: subtasks};
    });
  }

  Future<void> _toggleSubtaskDone({
    required String taskId,
    required Subtask subtask,
    required bool isDone,
  }) async {
    try {
      await toggleSubtaskDone(
        taskId: taskId,
        subtaskId: subtask.id,
        isDone: isDone,
      );
      await _refreshSubtasks(taskId);
    } catch (error, stackTrace) {
      debugPrint('Failed to toggle subtask: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('서브태스크 상태 변경에 실패했습니다.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _handleNotificationTap(_DashboardNotification notification) {
    final GroupStore groupStore = _groupStore;
    groupStore.selectGroup(notification.groupId);
    switch (notification.type) {
      case NotificationType.project:
      case NotificationType.task:
        if (mounted) {
          context.go('/app/projects');
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupStore = context.watch<GroupStore>();
    final groups = groupStore.groups;
    final Group? currentGroup = groupStore.currentGroup;
    final bool viewingAllGroups = groupStore.currentGroupId == null;
    final theme = Theme.of(context);

    return PageContainer(
      child: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            PageHeader(
              title: '대시보드',
              subtitle: '나에게 할당된 업무와 프로젝트 알림을 한 화면에서 확인하세요.',
              actions: [
                IconButton(
                  tooltip: '대시보드 새로고침',
                  onPressed: _isLoading ? null : _loadDashboardData,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              viewingAllGroups
                  ? '현재 범위: 전체 그룹 · 좌측 내 그룹 섹션에서 변경할 수 있습니다.'
                  : '현재 범위: ${currentGroup?.name ?? '선택된 그룹'} · 좌측 내 그룹 섹션에서 변경할 수 있습니다.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            PageSection(
              title: '일정 캘린더',
              description: '마감일 기준으로 할당된 태스크를 달력으로 확인하세요.',
              child: _buildCalendarSection(groups),
            ),
            const SizedBox(height: 24),
            PageSection(
              title: '나의 할 일',
              description: '선택된 범위 내에서 나에게 배정된 태스크와 서브태스크 목록',
              child: _buildTasksSection(groups),
            ),
            const SizedBox(height: 24),
            PageSection(
              title: '업데이트 알림',
              description: '프로젝트 생성 및 태스크 변경과 같은 최신 알림을 확인하세요.',
              child: _buildNotificationSection(groups),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarSection(List<Group> groups) {
    final theme = Theme.of(context);
    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          _errorMessage!,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      );
    }
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (groups.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('참여 중인 그룹이 없습니다. 캘린더를 보려면 그룹을 선택해주세요.'),
      );
    }
    final bool hasDatedTasks =
        _tasksByDay.isNotEmpty && _tasksByDay.values.any((tasks) => tasks.isNotEmpty);
    if (!hasDatedTasks && _undatedTasks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('마감일이 등록된 태스크가 없습니다. 태스크에 마감일을 지정해보세요.'),
      );
    }

    final DateTime? selectedDay = _selectedDay;
    final List<_AssignedTask> selectedDayTasks = selectedDay == null
        ? const <_AssignedTask>[]
        : _getTasksForDay(selectedDay);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TableCalendar<_AssignedTask>(
          firstDay: DateTime.utc(2000, 1, 1),
          lastDay: DateTime.utc(2100, 12, 31),
          focusedDay: _focusedDay,
          calendarFormat: _calendarFormat,
          availableCalendarFormats: const {
            CalendarFormat.month: '월',
            CalendarFormat.twoWeeks: '2주',
            CalendarFormat.week: '주',
          },
          selectedDayPredicate: (day) =>
              selectedDay != null && isSameDay(selectedDay, day),
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = _normalizeDay(selectedDay);
              _focusedDay = focusedDay;
            });
          },
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() {
                _calendarFormat = format;
              });
            }
          },
          eventLoader: _getTasksForDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          headerStyle: const HeaderStyle(formatButtonVisible: true),
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              shape: BoxShape.circle,
            ),
            todayTextStyle: TextStyle(
              color: theme.colorScheme.onSecondaryContainer,
            ),
            selectedDecoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
            selectedTextStyle: TextStyle(
              color: theme.colorScheme.onPrimary,
            ),
            markerDecoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          selectedDay == null
              ? '달력에서 날짜를 선택해 세부 일정을 확인하세요.'
              : '선택된 날짜: ${_formatDayLabel(selectedDay)}',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (selectedDay == null || selectedDayTasks.isEmpty)
          Text(
            '선택된 날짜에 표시할 태스크가 없습니다.',
            style: theme.textTheme.bodyMedium,
          )
        else
          Column(
            children: selectedDayTasks
                .map(
                  (task) => _CalendarTaskTile(
                    assignedTask: task,
                  ),
                )
                .toList(),
          ),
        if (_undatedTasks.isNotEmpty) ...[
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              '마감일 미지정 태스크 (${_undatedTasks.length})',
              style: theme.textTheme.titleSmall,
            ),
            children: _undatedTasks
                .map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _CalendarTaskTile(assignedTask: task),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildTasksSection(List<Group> groups) {
    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          _errorMessage!,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
        ),
      );
    }
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (groups.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('참여 중인 그룹이 없습니다. 그룹을 생성하거나 초대를 받아주세요.'),
      );
    }
    if (_assignedTasks.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('현재 할당된 태스크가 없습니다. 프로젝트에서 업무를 배정해보세요.'),
      );
    }
    return Column(
      children: _assignedTasks.map((assigned) {
        final taskSubtasks = _subtasks[assigned.task.id] ?? const <Subtask>[];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _TaskCard(
            assignedTask: assigned,
            subtasks: taskSubtasks,
            onToggleSubtask: (subtask, value) => _toggleSubtaskDone(
              taskId: assigned.task.id,
              subtask: subtask,
              isDone: value,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildNotificationSection(List<Group> groups) {
    if (_errorMessage != null) {
      return const SizedBox.shrink();
    }
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (groups.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('표시할 알림이 없습니다. 먼저 그룹을 선택해주세요.'),
      );
    }
    if (_notifications.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('최근 업데이트된 알림이 없습니다.'),
      );
    }
    return Column(
      children: _notifications
          .map(
            (notification) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _NotificationTile(
                notification: notification,
                onTap: () => _handleNotificationTap(notification),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _CalendarTaskTile extends StatelessWidget {
  const _CalendarTaskTile({required this.assignedTask});

  final _AssignedTask assignedTask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = assignedTask.task;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.event_note,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(task.title),
        subtitle: Text(
          '${assignedTask.group.name} · ${assignedTask.project.name}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              taskStatusToString(task.status),
              style: theme.textTheme.labelSmall,
            ),
            Text(
              taskPriorityToString(task.priority),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.assignedTask,
    required this.subtasks,
    required this.onToggleSubtask,
  });

  final _AssignedTask assignedTask;
  final List<Subtask> subtasks;
  final void Function(Subtask subtask, bool value) onToggleSubtask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = assignedTask.task;
    final project = assignedTask.project;
    final group = assignedTask.group;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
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
                  label: Text(taskStatusToString(task.status)),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(taskPriorityToString(task.priority)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${group.name} · ${project.name}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (task.description != null && task.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(task.description!, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 8),
            Text(
              '마감일: ${_formatDate(task.dueDate)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text('서브태스크', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (subtasks.isEmpty)
              Text(
                '등록된 서브태스크가 없습니다.',
                style: theme.textTheme.bodyMedium,
              )
            else
              Column(
                children: subtasks
                    .map(
                      (subtask) => CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: subtask.isDone,
                        onChanged: (value) {
                          if (value == null) return;
                          onToggleSubtask(subtask, value);
                        },
                        title: Text(subtask.title),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '등록되지 않음';
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${date.year}.${twoDigits(date.month)}.${twoDigits(date.day)}';
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, this.onTap});

  final _DashboardNotification notification;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: notification.type == NotificationType.project
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.secondaryContainer,
          child: Icon(
            notification.type == NotificationType.project
                ? Icons.source
                : Icons.task_alt,
            color: notification.type == NotificationType.project
                ? theme.colorScheme.onPrimaryContainer
                : theme.colorScheme.onSecondaryContainer,
          ),
        ),
        title: Text(notification.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notification.description),
            Text(
              '${notification.groupName} · ${notification.projectName}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        trailing: Text(
          _formatTime(notification.timestamp),
          style: theme.textTheme.bodySmall,
        ),
      ),
    );
  }

  String _formatTime(DateTime? timestamp) {
    if (timestamp == null) return '-';
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(timestamp.month)}/${twoDigits(timestamp.day)} '
        '${twoDigits(timestamp.hour)}:${twoDigits(timestamp.minute)}';
  }
}

class _AssignedTask {
  const _AssignedTask({
    required this.group,
    required this.project,
    required this.task,
  });

  final Group group;
  final Project project;
  final Task task;
}

enum NotificationType { project, task }

class _DashboardNotification {
  const _DashboardNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.projectName,
    required this.groupName,
    required this.timestamp,
    required this.type,
    required this.groupId,
    this.projectId,
    this.taskId,
  });

  final String id;
  final String title;
  final String description;
  final String projectName;
  final String groupName;
  final DateTime? timestamp;
  final NotificationType type;
  final String groupId;
  final String? projectId;
  final String? taskId;
}
