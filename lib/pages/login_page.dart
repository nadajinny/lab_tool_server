import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_store.dart';
import '../widgets/page_scaffold.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthStore authStore = context.watch<AuthStore>();
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      body: PageContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Lab Tool에 오신 것을 환영합니다',
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Google 계정으로 하나의 로그인만 하면 프로젝트, 태스크, 그룹을 모두 한 번에 관리할 수 있어요.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    Column(
                      children: const [
                        _LoginFeatureLine(
                          icon: Icons.dashboard_customize_outlined,
                          text: '대시보드에서 모든 워크스페이스 현황 확인',
                        ),
                        SizedBox(height: 10),
                        _LoginFeatureLine(
                          icon: Icons.group_outlined,
                          text: '그룹별 권한과 멤버 관리',
                        ),
                        SizedBox(height: 10),
                        _LoginFeatureLine(
                          icon: Icons.view_list_outlined,
                          text: '프로젝트/태스크 생성 및 서브태스크 트래킹',
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    if (authStore.errorMessage != null) ...[
                      Text(
                        authStore.errorMessage!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    FilledButton.icon(
                      onPressed:
                          authStore.isLoading ? null : authStore.signInWithGoogle,
                      icon: const Icon(Icons.login),
                      label: Text(
                        authStore.isLoading ? '로그인 중...' : 'Google 계정으로 로그인',
                      ),
                    ),
                    if (authStore.isLoading) ...[
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginFeatureLine extends StatelessWidget {
  const _LoginFeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(icon, size: 18, color: theme.colorScheme.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
