import 'package:flutter/material.dart';

import '../../models/task.dart';
import '../../services/user_directory.dart';

typedef CreateTaskSubmitter = Future<String?> Function({
  required String title,
  String? description,
  String? assigneeId,
  required TaskStatus status,
  required TaskPriority priority,
  DateTime? dueDate,
});

Future<void> showCreateTaskDialog({
  required BuildContext context,
  required CreateTaskSubmitter onSubmit,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final assigneeController = TextEditingController();
  TaskStatus status = TaskStatus.todo;
  TaskPriority priority = TaskPriority.medium;
  DateTime? dueDate;
  String? dialogError;
  bool isSubmitting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final navigator = Navigator.of(dialogContext);
      return StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> pickDueDate() async {
            final DateTime now = DateTime.now();
            final DateTime initial = dueDate ?? now;
            final DateTime? picked = await showDatePicker(
              context: dialogContext,
              initialDate: initial,
              firstDate: DateTime(now.year - 1),
              lastDate: DateTime(now.year + 5),
            );
            if (picked != null) {
              setDialogState(() {
                dueDate = picked;
              });
            }
          }

          Future<void> submit() async {
            if (isSubmitting) return;
            if (!(formKey.currentState?.validate() ?? false)) return;
            setDialogState(() {
              isSubmitting = true;
              dialogError = null;
            });
            String? assigneeUid;
            final String handleInput = assigneeController.text.trim();
            if (handleInput.isNotEmpty) {
              final profile = await UserDirectory.fetchByHandle(handleInput);
              if (profile == null) {
                setDialogState(() {
                  dialogError = '해당 핸들을 가진 사용자를 찾을 수 없습니다.';
                  isSubmitting = false;
                });
                return;
              }
              assigneeUid = profile.uid;
              assigneeController.text = profile.handle;
            }
            final result = await onSubmit(
              title: titleController.text.trim(),
              description: descriptionController.text.trim().isEmpty
                  ? null
                  : descriptionController.text.trim(),
              assigneeId: assigneeUid,
              status: status,
              priority: priority,
              dueDate: dueDate,
            );
            if (result == null) {
              if (navigator.mounted) {
                navigator.pop();
              }
            } else {
              setDialogState(() {
                dialogError = result;
                isSubmitting = false;
              });
            }
          }

          String dueDateLabel() {
            if (dueDate == null) {
              return '마감일: 등록되지 않음';
            }
            final local = dueDate!.toLocal();
            String two(int value) => value.toString().padLeft(2, '0');
            return '마감일: ${local.year}.${two(local.month)}.${two(local.day)}';
          }

          return AlertDialog(
            title: const Text('새 태스크 만들기'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 480,
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: '태스크 제목',
                          hintText: '예) 보고서 시각화 작업',
                        ),
                        autofocus: true,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '태스크 제목을 입력해주세요.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(
                          labelText: '설명 (선택)',
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: assigneeController,
                        decoration: const InputDecoration(
                          labelText: '담당자 핸들 (선택)',
                          hintText: '예: teammate#12345',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _buildDropdownField<TaskStatus>(
                            label: '상태',
                            value: status,
                            items: TaskStatus.values
                                .map(
                                  (value) => DropdownMenuItem<TaskStatus>(
                                    value: value,
                                    child: Text(taskStatusToString(value)),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => status = value);
                              }
                            },
                          ),
                          _buildDropdownField<TaskPriority>(
                            label: '우선순위',
                            value: priority,
                            items: TaskPriority.values
                                .map(
                                  (value) => DropdownMenuItem<TaskPriority>(
                                    value: value,
                                    child: Text(taskPriorityToString(value)),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => priority = value);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dueDateLabel(),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: pickDueDate,
                            icon: const Icon(Icons.event),
                            label: const Text('마감일 선택'),
                          ),
                          IconButton(
                            tooltip: '마감일 제거',
                            onPressed: () => setDialogState(() => dueDate = null),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          dialogError!,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () {
                        navigator.pop();
                      },
                child: const Text('취소'),
              ),
              FilledButton.icon(
                onPressed: isSubmitting ? null : submit,
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_task),
                label: Text(isSubmitting ? '추가 중...' : '추가'),
              ),
            ],
          );
        },
      );
    },
  );

  titleController.dispose();
  descriptionController.dispose();
  assigneeController.dispose();
}

Widget _buildDropdownField<T>({
  required String label,
  required T value,
  required List<DropdownMenuItem<T>> items,
  required ValueChanged<T?> onChanged,
}) {
  return SizedBox(
    width: 200,
    child: InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    ),
  );
}
