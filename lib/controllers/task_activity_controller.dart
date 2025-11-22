import 'package:flutter/foundation.dart';

import '../models/task.dart';
import '../services/task_service.dart';

class TaskActivityController extends ChangeNotifier {
  TaskActivityController({required this.taskId});

  final String taskId;

  List<TaskActivity> _logs = const <TaskActivity>[];
  bool _isLoading = false;
  String? _errorMessage;

  List<TaskActivity> get logs => _logs;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadActivityLogs() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final logs = await getTaskActivityLogs(taskId);
      _logs = logs;
    } catch (error, stackTrace) {
      debugPrint('Failed to load activity logs: $error\n$stackTrace');
      _errorMessage = '활동 로그를 불러오지 못했습니다.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addLog({
    required String userId,
    required String message,
  }) async {
    await addTaskActivityLog(
      taskId: taskId,
      userId: userId,
      message: message,
    );
    await loadActivityLogs();
  }
}
