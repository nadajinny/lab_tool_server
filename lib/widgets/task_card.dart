import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../services/task_service.dart';
import '../services/user_directory.dart';
import '../state/auth_store.dart';

class TaskCard extends StatefulWidget {
  const TaskCard({super.key, required this.task, this.onTaskUpdated});

  final Task task;
  final VoidCallback? onTaskUpdated;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  final TextEditingController _subtaskController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _assigneeController = TextEditingController();

  List<Subtask> _subtasks = const <Subtask>[];
  List<TaskComment> _comments = const <TaskComment>[];
  List<TaskActivity> _activityLogs = const <TaskActivity>[];

  bool _isLoadingSubtasks = false;
  bool _isAddingSubtask = false;
  bool _isLoadingComments = false;
  bool _isAddingComment = false;
  bool _isLoadingActivity = false;
  bool _isUpdatingTask = false;

  String? _subtaskError;
  String? _commentError;
  String? _activityError;
  String? _taskUpdateError;

  late TaskStatus _status;
  late TaskPriority _priority;
  DateTime? _dueDate;
  String? _assigneeHandle;
  String? _creatorHandle;

  @override
  void initState() {
    super.initState();
    _captureTaskSnapshot();
    _loadSubtasks();
    _loadComments();
    _loadActivityLogs();
  }

  void _captureTaskSnapshot() {
    _status = widget.task.status;
    _priority = widget.task.priority;
    _dueDate = widget.task.dueDate;
    _assigneeHandle = null;
    _creatorHandle = null;
    _assigneeController.clear();
    _loadHandles();
  }

  @override
  void didUpdateWidget(covariant TaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.id != widget.task.id) {
      _subtaskController.clear();
      _commentController.clear();
      _assigneeController.clear();
      _captureTaskSnapshot();
      setState(() {
        _subtasks = const <Subtask>[];
        _comments = const <TaskComment>[];
        _activityLogs = const <TaskActivity>[];
      });
      _loadSubtasks();
      _loadComments();
      _loadActivityLogs();
    } else if (
        oldWidget.task.status != widget.task.status ||
        oldWidget.task.priority != widget.task.priority ||
        oldWidget.task.assigneeId != widget.task.assigneeId ||
        oldWidget.task.dueDate != widget.task.dueDate) {
      setState(_captureTaskSnapshot);
    }
  }

  Future<void> _loadHandles() async {
    final List<Future<void>> futures = <Future<void>>[];
    final String? assigneeUid = widget.task.assigneeId;
    if (assigneeUid != null && assigneeUid.isNotEmpty) {
      futures.add(
        UserDirectory.fetchByUid(assigneeUid).then((profile) {
          if (!mounted || profile == null) return;
          setState(() {
            _assigneeHandle = profile.handle;
            _assigneeController.text = profile.handle;
          });
        }),
      );
    } else {
      _assigneeController.clear();
    }
    futures.add(
      UserDirectory.fetchByUid(widget.task.createdBy).then((profile) {
        if (!mounted || profile == null) return;
        setState(() {
          _creatorHandle = profile.handle;
        });
      }),
    );
    await Future.wait(futures);
  }

  @override
  void dispose() {
    _subtaskController.dispose();
    _commentController.dispose();
    _assigneeController.dispose();
    super.dispose();
  }

  String? _requireUserId() {
    final authStore = context.read<AuthStore>();
    final userId = authStore.user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인 후 이용해주세요.')),
      );
    }
    return userId;
  }

  Future<void> _loadSubtasks() async {
    setState(() {
      _isLoadingSubtasks = true;
      _subtaskError = null;
    });
    try {
      final subtasks = await getSubtasks(widget.task.id);
      if (!mounted) return;
      setState(() {
        _subtasks = subtasks;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to load subtasks: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _subtaskError = '서브태스크를 불러오지 못했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingSubtasks = false;
        });
      }
    }
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoadingComments = true;
      _commentError = null;
    });
    try {
      final comments = await getTaskComments(widget.task.id);
      if (!mounted) return;
      setState(() {
        _comments = comments;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to load comments: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _commentError = '댓글을 불러오지 못했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingComments = false;
        });
      }
    }
  }

  Future<void> _loadActivityLogs() async {
    setState(() {
      _isLoadingActivity = true;
      _activityError = null;
    });
    try {
      final logs = await getTaskActivityLogs(widget.task.id);
      if (!mounted) return;
      setState(() {
        _activityLogs = logs;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to load activity logs: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _activityError = '활동 로그를 불러오지 못했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingActivity = false;
        });
      }
    }
  }

  Future<void> _handleAddSubtask() async {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) {
      setState(() {
        _subtaskError = '서브태스크 제목을 입력해주세요.';
      });
      return;
    }

    setState(() {
      _isAddingSubtask = true;
      _subtaskError = null;
    });
    try {
      await addSubtask(taskId: widget.task.id, title: title);
      if (!mounted) return;
      _subtaskController.clear();
      await _loadSubtasks();
    } catch (error, stackTrace) {
      debugPrint('Failed to add subtask: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _subtaskError = '서브태스크 생성 중 문제가 발생했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAddingSubtask = false;
        });
      }
    }
  }

  Future<void> _handleAddComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) {
      setState(() {
        _commentError = '댓글 내용을 입력해주세요.';
      });
      return;
    }
    final userId = _requireUserId();
    if (userId == null) return;

    setState(() {
      _isAddingComment = true;
      _commentError = null;
    });
    try {
      await addTaskComment(
        taskId: widget.task.id,
        userId: userId,
        content: content,
      );
      if (!mounted) return;
      _commentController.clear();
      await _loadComments();
      await addTaskActivityLog(
        taskId: widget.task.id,
        userId: userId,
        message: '댓글을 남겼습니다.',
      );
      await _loadActivityLogs();
    } catch (error, stackTrace) {
      debugPrint('Failed to add comment: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _commentError = '댓글 작성 중 오류가 발생했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAddingComment = false;
        });
      }
    }
  }

  Future<void> _toggleSubtask(Subtask subtask, bool isDone) async {
    try {
      await toggleSubtaskDone(
        taskId: widget.task.id,
        subtaskId: subtask.id,
        isDone: isDone,
      );
      await _loadSubtasks();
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

  Future<void> _deleteSubtask(Subtask subtask) async {
    try {
      await deleteSubtask(taskId: widget.task.id, subtaskId: subtask.id);
      await _loadSubtasks();
    } catch (error, stackTrace) {
      debugPrint('Failed to delete subtask: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('서브태스크 삭제에 실패했습니다.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<bool> _updateTaskFields({
    TaskStatus? status,
    TaskPriority? priority,
    String? assigneeId,
    bool updateAssignee = false,
    DateTime? dueDate,
    bool updateDueDate = false,
    String? logMessage,
  }) async {
    final userId = _requireUserId();
    if (userId == null) return false;

    setState(() {
      _isUpdatingTask = true;
      _taskUpdateError = null;
    });
    try {
      await updateTask(
        taskId: widget.task.id,
        status: status,
        priority: priority,
        assigneeId: assigneeId,
        updateAssignee: updateAssignee,
        dueDate: dueDate,
        updateDueDate: updateDueDate,
      );
      if (logMessage != null && logMessage.isNotEmpty) {
        await addTaskActivityLog(
          taskId: widget.task.id,
          userId: userId,
          message: logMessage,
        );
      }
      widget.onTaskUpdated?.call();
      await _loadActivityLogs();
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to update task: $error\n$stackTrace');
      if (!mounted) return false;
      setState(() {
        _taskUpdateError = '태스크를 업데이트하지 못했습니다.';
      });
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingTask = false;
        });
      }
    }
  }

  Future<void> _handleStatusChanged(TaskStatus status) async {
    if (status == _status) return;
    final previous = taskStatusToString(_status);
    final next = taskStatusToString(status);
    final success = await _updateTaskFields(
      status: status,
      logMessage: '상태를 $previous → $next 로 변경했습니다.',
    );
    if (success && mounted) {
      setState(() => _status = status);
    }
  }

  Future<void> _handlePriorityChanged(TaskPriority priority) async {
    if (priority == _priority) return;
    final previous = taskPriorityToString(_priority);
    final next = taskPriorityToString(priority);
    final success = await _updateTaskFields(
      priority: priority,
      logMessage: '우선순위를 $previous → $next 로 변경했습니다.',
    );
    if (success && mounted) {
      setState(() => _priority = priority);
    }
  }

  Future<void> _handleSaveAssignee({bool clear = false}) async {
    final messenger = ScaffoldMessenger.of(context);
    final theme = Theme.of(context);
    final rawHandle = clear ? '' : _assigneeController.text.trim();
    String? nextUid;
    String? normalizedHandle;
    if (rawHandle.isNotEmpty) {
      final profile = await UserDirectory.fetchByHandle(rawHandle);
      if (profile == null) {
        messenger.showSnackBar(
          SnackBar(
            content: const Text('해당 핸들을 가진 사용자를 찾을 수 없습니다.'),
            backgroundColor: theme.colorScheme.error,
          ),
        );
        return;
      }
      nextUid = profile.uid;
      normalizedHandle = profile.handle;
      _assigneeController.text = normalizedHandle;
    }
    final success = await _updateTaskFields(
      assigneeId: nextUid ?? '',
      updateAssignee: true,
      logMessage: rawHandle.isEmpty
          ? '담당자를 해제했습니다.'
          : '담당자를 ${normalizedHandle ?? rawHandle} 로 변경했습니다.',
    );
    if (success && mounted) {
      setState(() {
        _assigneeHandle = rawHandle.isEmpty ? null : normalizedHandle ?? rawHandle;
        if (rawHandle.isEmpty) {
          _assigneeController.clear();
        } else if (normalizedHandle != null) {
          _assigneeController.text = normalizedHandle;
        }
      });
    }
  }

  Future<void> _pickDueDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = _dueDate ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    final success = await _updateTaskFields(
      dueDate: picked,
      updateDueDate: true,
      logMessage: '마감일을 ${_formatDateOnly(picked)} 로 변경했습니다.',
    );
    if (success && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _clearDueDate() async {
    if (_dueDate == null) return;
    final success = await _updateTaskFields(
      dueDate: null,
      updateDueDate: true,
      logMessage: '마감일을 제거했습니다.',
    );
    if (success && mounted) {
      setState(() => _dueDate = null);
    }
  }

  String _formatTimestamp(DateTime? date) {
    if (date == null) return '시간 정보 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }

  String _formatDateOnly(DateTime? date) {
    if (date == null) return '마감일 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
    final bool hasDescription = (task.description ?? '').isNotEmpty;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                  label: Text(taskPriorityToString(_priority)),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(taskStatusToString(_status)),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: _status == TaskStatus.done
                      ? theme.colorScheme.primaryContainer
                      : null,
                ),
              ],
            ),
            if (hasDescription) ...[
              const SizedBox(height: 8),
              Text(
                task.description!,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              _assigneeHandle == null
                  ? '담당자: 미지정'
                  : '담당자: $_assigneeHandle',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              '마감일: ${_formatDateOnly(_dueDate)}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              task.createdAt == null
                  ? '생성일: 서버 시간 대기중'
                  : '생성일: ${_formatTimestamp(task.createdAt)}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              '생성자: ${_creatorHandle ?? '확인 중'}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _buildTaskEditor(theme),
            const SizedBox(height: 16),
            _buildSubtaskSection(theme),
            const SizedBox(height: 16),
            _buildCommentsSection(theme),
            const SizedBox(height: 16),
            _buildActivitySection(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskEditor(ThemeData theme) {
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
              child: _buildTaskEditorDropdown<TaskStatus>(
                label: '상태',
                value: _status,
                items: TaskStatus.values
                    .map(
                      (status) => DropdownMenuItem<TaskStatus>(
                        value: status,
                        child: Text(taskStatusToString(status)),
                      ),
                    )
                    .toList(),
                onChanged: _isUpdatingTask
                    ? null
                    : (value) {
                        if (value != null) {
                          _handleStatusChanged(value);
                        }
                      },
              ),
            ),
            SizedBox(
              width: 200,
              child: _buildTaskEditorDropdown<TaskPriority>(
                label: '우선순위',
                value: _priority,
                items: TaskPriority.values
                    .map(
                      (priority) => DropdownMenuItem<TaskPriority>(
                        value: priority,
                        child: Text(taskPriorityToString(priority)),
                      ),
                    )
                    .toList(),
                onChanged: _isUpdatingTask
                    ? null
                    : (value) {
                        if (value != null) {
                          _handlePriorityChanged(value);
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
                controller: _assigneeController,
                decoration: const InputDecoration(
                  labelText: '담당자 핸들',
                  hintText: '예: teammate#12345',
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _isUpdatingTask ? null : () => _handleSaveAssignee(),
              icon: const Icon(Icons.save),
              label: const Text('저장'),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: '담당자 해제',
              onPressed: _isUpdatingTask
                  ? null
                  : () => _handleSaveAssignee(clear: true),
              icon: const Icon(Icons.clear),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                '현재 마감일: ${_formatDateOnly(_dueDate)}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _isUpdatingTask ? null : _pickDueDate,
              icon: const Icon(Icons.event),
              label: const Text('마감일 변경'),
            ),
            IconButton(
              tooltip: '마감일 제거',
              onPressed: _isUpdatingTask ? null : _clearDueDate,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        if (_taskUpdateError != null) ...[
          const SizedBox(height: 8),
          Text(
            _taskUpdateError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        if (_isUpdatingTask)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }

  Widget _buildTaskEditorDropdown<T>({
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

  Widget _buildSectionHeader({
    required ThemeData theme,
    required String title,
    required VoidCallback onRefresh,
    bool isLoading = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: theme.textTheme.titleSmall),
        ),
        IconButton(
          tooltip: '새로고침',
          onPressed: isLoading ? null : onRefresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildSubtaskSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme: theme,
          title: '서브태스크',
          onRefresh: _loadSubtasks,
          isLoading: _isLoadingSubtasks,
        ),
        const SizedBox(height: 4),
        if (_isLoadingSubtasks)
          const LinearProgressIndicator()
        else if (_subtasks.isEmpty)
          Text('등록된 서브태스크가 없습니다.', style: theme.textTheme.bodyMedium)
        else
          Column(
            children: _subtasks.map((subtask) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: subtask.isDone,
                  onChanged: (value) => _toggleSubtask(subtask, value ?? false),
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
                  onPressed: () => _deleteSubtask(subtask),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _subtaskController,
          decoration: const InputDecoration(
            labelText: '새 서브태스크',
            hintText: '체크리스트 항목을 입력하세요.',
          ),
        ),
        if (_subtaskError != null) ...[
          const SizedBox(height: 8),
          Text(
            _subtaskError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: _isAddingSubtask ? null : _handleAddSubtask,
            icon: const Icon(Icons.add),
            label: Text(_isAddingSubtask ? '추가 중...' : '서브태스크 추가'),
          ),
        ),
      ],
    );
  }

  Widget _buildCommentsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme: theme,
          title: '댓글',
          onRefresh: _loadComments,
          isLoading: _isLoadingComments,
        ),
        const SizedBox(height: 4),
        if (_isLoadingComments)
          const LinearProgressIndicator()
        else if (_comments.isEmpty)
          Text('아직 댓글이 없습니다.', style: theme.textTheme.bodyMedium)
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _comments.length,
            separatorBuilder: (_, index) => const Divider(height: 8),
            itemBuilder: (context, index) {
              final comment = _comments[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(comment.content),
                subtitle: Text(
                  '작성자: ${comment.userId} • ${_formatTimestamp(comment.createdAt)}',
                  style: theme.textTheme.bodySmall,
                ),
              );
            },
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _commentController,
          maxLines: 3,
          minLines: 2,
          decoration: const InputDecoration(
            labelText: '댓글 남기기',
            hintText: '업무 메모나 질문을 남겨보세요.',
          ),
        ),
        if (_commentError != null) ...[
          const SizedBox(height: 8),
          Text(
            _commentError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _isAddingComment ? null : _handleAddComment,
            icon: const Icon(Icons.send),
            label: Text(_isAddingComment ? '등록 중...' : '댓글 등록'),
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme: theme,
          title: '활동 로그',
          onRefresh: _loadActivityLogs,
          isLoading: _isLoadingActivity,
        ),
        const SizedBox(height: 4),
        if (_isLoadingActivity)
          const LinearProgressIndicator()
        else if (_activityLogs.isEmpty)
          Text('아직 기록된 활동이 없습니다.', style: theme.textTheme.bodyMedium)
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _activityLogs.length,
            separatorBuilder: (_, index) => const Divider(height: 8),
            itemBuilder: (context, index) {
              final log = _activityLogs[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(log.message),
                subtitle: Text(
                  'by ${log.userId} • ${_formatTimestamp(log.createdAt)}',
                  style: theme.textTheme.bodySmall,
                ),
              );
            },
          ),
        if (_activityError != null) ...[
          const SizedBox(height: 8),
          Text(
            _activityError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
