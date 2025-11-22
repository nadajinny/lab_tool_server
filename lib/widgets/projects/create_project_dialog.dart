import 'package:flutter/material.dart';

typedef CreateProjectSubmitter = Future<String?> Function({
  required String name,
  String? description,
});

Future<void> showCreateProjectDialog({
  required BuildContext context,
  required CreateProjectSubmitter onSubmit,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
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
              isSubmitting = true;
              dialogError = null;
            });
            final result = await onSubmit(
              name: nameController.text.trim(),
              description: descriptionController.text.trim().isEmpty
                  ? null
                  : descriptionController.text.trim(),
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

          return AlertDialog(
            title: const Text('새 프로젝트 만들기'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: '프로젝트 이름',
                          hintText: '예) 프론트엔드 개발',
                        ),
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '프로젝트 이름을 입력해주세요.';
                          }
                          if (value.trim().length < 2) {
                            return '2글자 이상 입력해주세요.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(
                          labelText: '설명 (선택)',
                          helperText: '나중에 자유롭게 수정할 수 있습니다.',
                        ),
                        minLines: 2,
                        maxLines: 4,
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
                    : const Icon(Icons.add),
                label: Text(isSubmitting ? '생성 중...' : '생성'),
              ),
            ],
          );
        },
      );
    },
  );

  nameController.dispose();
  descriptionController.dispose();
}
