import 'package:flutter/material.dart';

import '../../controllers/task_activity_controller.dart';
import 'task_section_header.dart';

class TaskActivitySection extends StatelessWidget {
  const TaskActivitySection({super.key, required this.controller});

  final TaskActivityController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TaskSectionHeader(
              title: '활동 로그',
              isLoading: controller.isLoading,
              onRefresh: controller.loadActivityLogs,
            ),
            const SizedBox(height: 4),
            if (controller.isLoading)
              const LinearProgressIndicator()
            else if (controller.logs.isEmpty)
              Text('아직 기록된 활동이 없습니다.', style: theme.textTheme.bodyMedium)
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.logs.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 8),
                itemBuilder: (context, index) {
                  final log = controller.logs[index];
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
            if (controller.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                controller.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  String _formatTimestamp(DateTime? date) {
    if (date == null) return '시간 정보 없음';
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${twoDigits(local.month)}.${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}
