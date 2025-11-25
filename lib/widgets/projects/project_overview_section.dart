import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../models/project.dart';
import '../../models/project_file.dart';
import '../../models/project_note.dart';

class ProjectOverviewSection extends StatelessWidget {
  const ProjectOverviewSection({
    super.key,
    required this.project,
    required this.notes,
    required this.isLoadingNotes,
    required this.notesErrorMessage,
    required this.onAddNote,
    required this.onDeleteNote,
    required this.files,
    required this.isLoadingFiles,
    required this.isUploadingFile,
    required this.filesErrorMessage,
    required this.onUploadFile,
    required this.onDeleteFile,
  });

  final Project project;
  final List<ProjectNote> notes;
  final bool isLoadingNotes;
  final String? notesErrorMessage;
  final VoidCallback onAddNote;
  final ValueChanged<ProjectNote> onDeleteNote;
  final List<ProjectFile> files;
  final bool isLoadingFiles;
  final bool isUploadingFile;
  final String? filesErrorMessage;
  final VoidCallback onUploadFile;
  final ValueChanged<ProjectFile> onDeleteFile;

  static final DateFormat _dateFormat = DateFormat('yyyy.MM.dd HH:mm');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '프로젝트 개요',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        _buildDescriptionCard(theme),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth > 820;
            final notesCard = _buildNotesCard(context, theme);
            final filesCard = _buildFilesCard(context, theme);
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: notesCard),
                  const SizedBox(width: 16),
                  Expanded(child: filesCard),
                ],
              );
            }
            return Column(
              children: [notesCard, const SizedBox(height: 16), filesCard],
            );
          },
        ),
      ],
    );
  }

  Widget _buildDescriptionCard(ThemeData theme) {
    final text = project.description.trim().isEmpty
        ? '설명이 아직 입력되지 않았습니다. "프로젝트 편집" 기능이 추가될 때까지 노트에 필요한 정보를 남겨주세요.'
        : project.description;
    return _OverviewContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '기본 정보',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(text, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildNotesCard(BuildContext context, ThemeData theme) {
    return _OverviewContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '프로젝트 노트',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: '노트 추가',
                icon: const Icon(Icons.add_comment),
                onPressed: onAddNote,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoadingNotes)
            const Center(child: CircularProgressIndicator())
          else if (notesErrorMessage != null)
            Text(
              notesErrorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            )
          else if (notes.isEmpty)
            Text(
              '아직 저장된 노트가 없습니다. 프로젝트 관련 회의 노트나 참고 링크를 자유롭게 남겨보세요.',
              style: theme.textTheme.bodySmall,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final note = notes[index];
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: theme.colorScheme.surface,
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.4,
                      ),
                    ),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              note.title,
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: '노트 삭제',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => onDeleteNote(note),
                          ),
                        ],
                      ),
                      Text(
                        _formatTimestamp(note.updatedAt ?? note.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(note.content, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                );
              },
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemCount: notes.length,
            ),
        ],
      ),
    );
  }

  Widget _buildFilesCard(BuildContext context, ThemeData theme) {
    return _OverviewContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '파일 관리',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: isUploadingFile ? null : onUploadFile,
                icon: isUploadingFile
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file),
                label: Text(isUploadingFile ? '업로드 중...' : '파일 업로드'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoadingFiles)
            const Center(child: CircularProgressIndicator())
          else if (filesErrorMessage != null)
            Text(
              filesErrorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            )
          else if (files.isEmpty)
            Text(
              '아직 업로드된 파일이 없습니다. 기획 문서, 회의록, 참고 자료 등을 업로드해보세요.',
              style: theme.textTheme.bodySmall,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final file = files[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.insert_drive_file),
                  title: Text(
                    file.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${_formatTimestamp(file.uploadedAt)} • ${_formatSize(file.size)}',
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: '다운로드',
                        icon: const Icon(Icons.download),
                        onPressed: () => _openFile(context, file.downloadUrl),
                      ),
                      IconButton(
                        tooltip: '삭제',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => onDeleteFile(file),
                      ),
                    ],
                  ),
                );
              },
              separatorBuilder: (context, index) => const Divider(),
              itemCount: files.length,
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime? dateTime) {
    if (dateTime == null) return '방금 전';
    return _dateFormat.format(dateTime);
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      final kb = bytes / 1024;
      return '${kb.toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  Future<void> _openFile(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    if (url.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('다운로드 링크가 제공되지 않았습니다.')),
      );
      return;
    }
    final launched = await launchUrlString(url);
    if (!launched) {
      messenger.showSnackBar(
        const SnackBar(content: Text('파일을 열 수 없습니다. 다른 브라우저에서 시도해주세요.')),
      );
    }
  }
}

class _OverviewContainer extends StatelessWidget {
  const _OverviewContainer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: child,
    );
  }
}
