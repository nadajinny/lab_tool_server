import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart' as task_service;

class TaskSubtaskController extends ChangeNotifier {
  TaskSubtaskController({required this.taskId})
      : inputController = TextEditingController();

  final String taskId;
  final TextEditingController inputController;

  List<Subtask> _subtasks = const <Subtask>[];
  bool _isLoading = false;
  bool _isAdding = false;
  String? _errorMessage;

  List<Subtask> get subtasks => _subtasks;
  bool get isLoading => _isLoading;
  bool get isAdding => _isAdding;
  String? get errorMessage => _errorMessage;

  Future<void> loadSubtasks() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await task_service.getSubtasks(taskId);
      _subtasks = results;
    } catch (error, stackTrace) {
      debugPrint('Failed to load subtasks: $error\n$stackTrace');
      _errorMessage = '서브태스크를 불러오지 못했습니다.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSubtask() async {
    final title = inputController.text.trim();
    if (title.isEmpty) {
      _errorMessage = '서브태스크 제목을 입력해주세요.';
      notifyListeners();
      return;
    }
    _isAdding = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await task_service.addSubtask(taskId: taskId, title: title);
      inputController.clear();
      await loadSubtasks();
    } catch (error, stackTrace) {
      debugPrint('Failed to add subtask: $error\n$stackTrace');
      _errorMessage = '서브태스크 생성 중 문제가 발생했습니다.';
    } finally {
      _isAdding = false;
      notifyListeners();
    }
  }

  Future<bool> toggleSubtask(Subtask subtask, bool isDone) async {
    try {
      await task_service.toggleSubtaskDone(
        taskId: taskId,
        subtaskId: subtask.id,
        isDone: isDone,
      );
      await loadSubtasks();
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to toggle subtask: $error\n$stackTrace');
      return false;
    }
  }

  Future<bool> deleteSubtask(Subtask subtask) async {
    try {
      await task_service.deleteSubtask(taskId: taskId, subtaskId: subtask.id);
      await loadSubtasks();
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to delete subtask: $error\n$stackTrace');
      return false;
    }
  }

  @override
  void dispose() {
    inputController.dispose();
    super.dispose();
  }
}
