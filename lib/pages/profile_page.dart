import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/user_directory.dart';
import '../services/user_profile_service.dart';
import '../state/auth_store.dart';
import '../widgets/page_scaffold.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nicknameController = TextEditingController();
  bool _didInit = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authStore = context.watch<AuthStore>();
    final profile = authStore.profile;
    final user = authStore.user;

    if (!_didInit && profile != null) {
      _nicknameController.text = profile.displayName.isNotEmpty
          ? profile.displayName
          : profile.userId;
      _didInit = true;
    }

    return PageContainer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const PageHeader(
            title: '내 프로필',
            subtitle: '핸들을 확인하고 닉네임을 변경하면 새 태그가 발급됩니다.',
          ),
          const SizedBox(height: 24),
          if (user == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('프로필을 확인하려면 먼저 로그인해주세요.'),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '현재 핸들',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile?.handle ?? '생성 중...',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '닉네임을 변경하면 새 태그 5자리가 자동으로 할당됩니다. 저장 후 그룹/친구들에게 새로운 핸들을 안내해주세요.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        controller: _nicknameController,
                        decoration: const InputDecoration(
                          labelText: '닉네임',
                          helperText: '예: jinsun.dev',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '닉네임을 입력해주세요.';
                          }
                          if (value.trim().length < 3) {
                            return '닉네임은 3글자 이상이어야 합니다.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_errorMessage != null)
                      Text(
                        _errorMessage!,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.error),
                      ),
                    if (_successMessage != null)
                      Text(
                        _successMessage!,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.primary),
                      ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : () => _saveNickname(user),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? '저장 중...' : '닉네임 저장'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _saveNickname(AppUser? user) async {
    if (user == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      final updated = await UserProfileService.updateNickname(
        uid: user.uid,
        newNickname: _nicknameController.text.trim(),
        photoUrl: user.photoUrl,
      );
      UserDirectory.cacheProfile(updated);
      if (mounted) {
        context.read<AuthStore>().updateProfile(updated);
        setState(() {
          _successMessage = '새 핸들이 생성되었습니다: ${updated.handle}';
        });
      }
    } catch (error) {
      setState(() {
        _errorMessage = '닉네임을 저장하지 못했습니다. 잠시 후 다시 시도해주세요.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}
