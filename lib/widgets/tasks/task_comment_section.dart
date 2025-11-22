import 'package:flutter/material.dart';

import '../../controllers/task_comment_controller.dart';
import 'task_section_header.dart';

class TaskCommentSection extends StatelessWidget {
  const TaskCommentSection({super.key, required this.controller});

  final TaskCommentController controller;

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
              title: '댓글',
              isLoading: controller.isLoading,
              onRefresh: controller.loadComments,
            ),
            const SizedBox(height: 4),
            if (controller.isLoading)
              const LinearProgressIndicator()
            else if (controller.comments.isEmpty)
              Text('아직 댓글이 없습니다.', style: theme.textTheme.bodyMedium)
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.comments.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 8),
                itemBuilder: (context, index) {
                  final comment = controller.comments[index];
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
              controller: controller.inputController,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '댓글 남기기',
                hintText: '업무 메모나 질문을 남겨보세요.',
              ),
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
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: controller.isSubmitting ? null : controller.addComment,
                icon: const Icon(Icons.send),
                label:
                    Text(controller.isSubmitting ? '등록 중...' : '댓글 등록'),
              ),
            ),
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
