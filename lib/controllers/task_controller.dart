import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart' as task_service;
import '../services/user_directory.dart';
import '../state/auth_store.dart';
import 'task_activity_controller.dart';
import 'task_comment_controller.dart';
import 'task_subtask_controller.dart';

class TaskController extends ChangeNotifier {
  TaskController({
    required this.task,
    required AuthStore authStore,
    this.onTaskUpdated,
  })  : _authStore = authStore,
        assigneeController = TextEditingController() {
    _status = task.status;
    _priority = task.priority;
    _dueDate = task.dueDate;

    activity = TaskActivityController(taskId: task.id);
    subtasks = TaskSubtaskController(taskId: task.id);
    comments = TaskCommentController(
      taskId: task.id,
      authStore: authStore,
      activityController: activity,
    );

    _initialize();
  }

  final Task task;
  final AuthStore _authStore;
  final VoidCallback? onTaskUpdated;
  final TextEditingController assigneeController;

  late final TaskActivityController activity;
  late final TaskSubtaskController subtasks;
  late final TaskCommentController comments;

  late TaskStatus _status;
  late TaskPriority _priority;
  DateTime? _dueDate;
  String? _assigneeHandle;
  String? _creatorHandle;
  bool _isUpdating = false;
  bool _isLoadingHandles = false;
  String? _taskUpdateError;
  String? _assigneeError;

  TaskStatus get status => _status;
  TaskPriority get priority => _priority;
  DateTime? get dueDate => _dueDate;
  String? get assigneeHandle => _assigneeHandle;
  String? get creatorHandle => _creatorHandle;
  bool get isUpdating => _isUpdating;
  bool get isLoadingHandles => _isLoadingHandles;
  String? get taskUpdateError => _taskUpdateError;
  String? get assigneeError => _assigneeError;

  Future<void> _initialize() async {
    await Future.wait([
      subtasks.loadSubtasks(),
      comments.loadComments(),
      activity.loadActivityLogs(),
      _loadHandles(),
    ]);
  }

  Future<void> _loadHandles() async {
    _isLoadingHandles = true;
    notifyListeners();
    try {
      final futures = <Future<void>>[];
      final assigneeId = task.assigneeId;
      if (assigneeId != null && assigneeId.isNotEmpty) {
        futures.add(
          UserDirectory.fetchByUid(assigneeId).then((profile) {
            if (profile == null) return;
            _assigneeHandle = profile.handle;
            assigneeController.text = profile.handle;
          }),
        );
      } else {
        assigneeController.clear();
        _assigneeHandle = null;
      }
      futures.add(
        UserDirectory.fetchByUid(task.createdBy).then((profile) {
          _creatorHandle = profile?.handle;
        }),
      );
      await Future.wait(futures);
    } catch (error, stackTrace) {
      debugPrint('Failed to load handles: $error\n$stackTrace');
    } finally {
      _isLoadingHandles = false;
      notifyListeners();
    }
  }

  Future<void> changeStatus(TaskStatus next) async {
    if (next == _status) return;
    final previous = taskStatusToString(_status);
    final label = taskStatusToString(next);
    final success = await _updateTaskFields(
      status: next,
      logMessage: '상태를 $previous → $label 로 변경했습니다.',
    );
    if (success) {
      _status = next;
      notifyListeners();
    }
  }

  Future<void> changePriority(TaskPriority next) async {
    if (next == _priority) return;
    final previous = taskPriorityToString(_priority);
    final label = taskPriorityToString(next);
    final success = await _updateTaskFields(
      priority: next,
      logMessage: '우선순위를 $previous → $label 로 변경했습니다.',
    );
    if (success) {
      _priority = next;
      notifyListeners();
    }
  }

  Future<void> clearAssignee() {
    return saveAssigneeHandle('');
  }

  Future<void> saveAssigneeHandle(String? rawHandle) async {
    final handle = rawHandle ?? assigneeController.text.trim();
    _assigneeError = null;
    if (handle.isEmpty) {
      final success = await _updateTaskFields(
        assigneeId: '',
        updateAssignee: true,
        logMessage: '담당자를 해제했습니다.',
      );
      if (success) {
        _assigneeHandle = null;
        assigneeController.clear();
        notifyListeners();
      }
      return;
    }
    final profile = await UserDirectory.fetchByHandle(handle);
    if (profile == null) {
      _assigneeError = '해당 핸들을 가진 사용자를 찾을 수 없습니다.';
      notifyListeners();
      return;
    }
    final success = await _updateTaskFields(
      assigneeId: profile.uid,
      updateAssignee: true,
      logMessage: '담당자를 ${profile.handle} 로 변경했습니다.',
    );
    if (success) {
      _assigneeHandle = profile.handle;
      assigneeController.text = profile.handle;
      notifyListeners();
    }
  }

  Future<void> updateDueDate(DateTime? nextDate) async {
    final success = await _updateTaskFields(
      dueDate: nextDate,
      updateDueDate: true,
      logMessage: nextDate == null
          ? '마감일을 제거했습니다.'
          : '마감일을 ${_formatDateOnly(nextDate)} 로 변경했습니다.',
    );
    if (success) {
      _dueDate = nextDate;
      notifyListeners();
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
    final userId = _authStore.user?.uid;
    if (userId == null) {
      _taskUpdateError = '로그인 후 이용해주세요.';
      notifyListeners();
      return false;
    }
    _isUpdating = true;
    _taskUpdateError = null;
    notifyListeners();
    try {
      await task_service.updateTask(
        taskId: task.id,
        status: status,
        priority: priority,
        assigneeId: assigneeId,
        updateAssignee: updateAssignee,
        dueDate: dueDate,
        updateDueDate: updateDueDate,
      );
      if (logMessage != null && logMessage.isNotEmpty) {
        await activity.addLog(userId: userId, message: logMessage);
      } else {
        await activity.loadActivityLogs();
      }
      onTaskUpdated?.call();
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to update task: $error\n$stackTrace');
      _taskUpdateError = '태스크를 업데이트하지 못했습니다.';
      return false;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  String _formatDateOnly(DateTime date) {
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)}';
  }

  @override
  void dispose() {
    assigneeController.dispose();
    subtasks.dispose();
    comments.dispose();
    activity.dispose();
    super.dispose();
  }
}
