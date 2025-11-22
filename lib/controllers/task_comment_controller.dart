import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart' as task_service;
import '../state/auth_store.dart';
import 'task_activity_controller.dart';

class TaskCommentController extends ChangeNotifier {
  TaskCommentController({
    required this.taskId,
    required AuthStore authStore,
    required this.activityController,
  })  : _authStore = authStore,
        inputController = TextEditingController();

  final String taskId;
  final AuthStore _authStore;
  final TaskActivityController activityController;
  final TextEditingController inputController;

  List<TaskComment> _comments = const <TaskComment>[];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<TaskComment> get comments => _comments;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> loadComments() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final data = await task_service.getTaskComments(taskId);
      _comments = data;
    } catch (error, stackTrace) {
      debugPrint('Failed to load comments: $error\n$stackTrace');
      _errorMessage = '댓글을 불러오지 못했습니다.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addComment() async {
    final trimmed = inputController.text.trim();
    if (trimmed.isEmpty) {
      _errorMessage = '댓글 내용을 입력해주세요.';
      notifyListeners();
      return;
    }
    final userId = _authStore.user?.uid;
    if (userId == null) {
      _errorMessage = '로그인 후 이용해주세요.';
      notifyListeners();
      return;
    }
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await task_service.addTaskComment(
        taskId: taskId,
        userId: userId,
        content: trimmed,
      );
      inputController.clear();
      await loadComments();
      await activityController.addLog(
        userId: userId,
        message: '댓글을 남겼습니다.',
      );
    } catch (error, stackTrace) {
      debugPrint('Failed to add comment: $error\n$stackTrace');
      _errorMessage = '댓글 작성 중 오류가 발생했습니다.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    inputController.dispose();
    super.dispose();
  }
}
