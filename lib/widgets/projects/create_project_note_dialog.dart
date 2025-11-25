import 'package:flutter/material.dart';

typedef ProjectNoteSubmitter =
    Future<String?> Function({required String title, required String content});

Future<void> showProjectNoteDialog({
  required BuildContext context,
  required ProjectNoteSubmitter onSubmit,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  String? dialogError;
  bool isSubmitting = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final navigator = Navigator.of(dialogContext);
      return StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> submit() async {
            if (isSubmitting) return;
            if (!(formKey.currentState?.validate() ?? false)) return;
            setDialogState(() {
              dialogError = null;
              isSubmitting = true;
            });
            final result = await onSubmit(
              title: titleController.text.trim(),
              content: contentController.text.trim(),
            );
            if (result == null) {
              if (navigator.mounted) navigator.pop();
            } else {
              setDialogState(() {
                dialogError = result;
                isSubmitting = false;
              });
            }
          }

          return AlertDialog(
            title: const Text('프로젝트 노트 작성'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 460,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: '제목',
                          hintText: '예) 디자인 리뷰 회의 노트',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '제목을 입력해주세요.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: contentController,
                        decoration: const InputDecoration(
                          labelText: '내용',
                          helperText: '마크다운 없이 일반 텍스트로 작성됩니다.',
                        ),
                        minLines: 4,
                        maxLines: 8,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '내용을 입력해주세요.';
                          }
                          return null;
                        },
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          dialogError!,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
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
                onPressed: isSubmitting ? null : () => navigator.pop(),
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
                    : const Icon(Icons.save),
                label: Text(isSubmitting ? '저장 중...' : '저장'),
              ),
            ],
          );
        },
      );
    },
  );

  titleController.dispose();
  contentController.dispose();
}
