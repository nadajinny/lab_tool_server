import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'pages/dashboard_page.dart';
import 'pages/group_detail_page.dart';
import 'pages/groups_page.dart';
import 'pages/login_page.dart';
import 'pages/projects_page.dart';
import 'pages/messages_page.dart';
import 'pages/profile_page.dart';
import 'state/auth_store.dart';
import 'state/group_store.dart';
import 'state/social_store.dart';
import 'widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _initializeGoogleSignIn();
  runApp(const MyApp());
}

Future<void> _initializeGoogleSignIn() async {
  if (kIsWeb || !_supportsNativeGoogleSignIn()) return;
  String? clientId;
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      clientId = DefaultFirebaseOptions.ios.iosClientId;
      break;
    case TargetPlatform.macOS:
      clientId = DefaultFirebaseOptions.macos.iosClientId;
      break;
    default:
      clientId = null;
  }
  await GoogleSignIn.instance.initialize(clientId: clientId);
}

bool _supportsNativeGoogleSignIn() {
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthStore _authStore;
  late final GroupStore _groupStore;
  late final SocialStore _socialStore;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authStore = AuthStore();
    _groupStore = GroupStore(authStore: _authStore);
    _socialStore = SocialStore();
    _router = _buildRouter();
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/login',
      refreshListenable: _authStore,
      redirect: (context, state) {
        final bool isLoggedIn = _authStore.user != null;
        final bool isLoggingIn = state.matchedLocation == '/login';

        if (!isLoggedIn) {
          return isLoggingIn ? null : '/login';
        }

        if (isLoggingIn) {
          return '/app/dashboard';
        }

        if (state.matchedLocation == '/app') {
          return '/app/dashboard';
        }

        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(state: state, child: child),
          routes: [
            GoRoute(
              path: '/app/dashboard',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: DashboardPage()),
            ),
            GoRoute(
              path: '/app/groups',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: GroupsPage()),
            ),
            GoRoute(
              path: '/app/groups/:groupId',
              pageBuilder: (context, state) {
                final groupId = state.pathParameters['groupId'] ?? '';
                return NoTransitionPage(
                  child: GroupDetailPage(groupId: groupId),
                );
              },
            ),
            GoRoute(
              path: '/app/projects',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: ProjectsPage()),
            ),
            GoRoute(
              path: '/app/messages',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: MessagesPage()),
            ),
            GoRoute(
              path: '/app/profile',
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: ProfilePage()),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _groupStore.dispose();
    _socialStore.dispose();
    _authStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.black,
      brightness: Brightness.light,
    ).copyWith(
      primary: Colors.black,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: Colors.black87,
    );
    final ThemeData baseTheme = ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
    );
    final TextTheme readableTextTheme = baseTheme.textTheme.copyWith(
      headlineLarge: baseTheme.textTheme.headlineLarge?.copyWith(
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      headlineMedium: baseTheme.textTheme.headlineMedium?.copyWith(
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: baseTheme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleMedium: baseTheme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(height: 1.6),
      bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(height: 1.5),
      bodySmall: baseTheme.textTheme.bodySmall?.copyWith(height: 1.4),
    ).apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthStore>.value(value: _authStore),
        ChangeNotifierProvider<GroupStore>.value(value: _groupStore),
        ChangeNotifierProvider<SocialStore>.value(value: _socialStore),
      ],
      child: MaterialApp.router(
        title: 'Lab Tool',
        theme: baseTheme.copyWith(
          scaffoldBackgroundColor: const Color(0xFFF5F7FB),
          textTheme: readableTextTheme,
          appBarTheme: baseTheme.appBarTheme.copyWith(
            backgroundColor: Colors.white,
            foregroundColor: colorScheme.onSurface,
            elevation: 0,
            centerTitle: false,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            titleTextStyle: readableTextTheme.titleLarge,
          ),
          cardTheme: baseTheme.cardTheme.copyWith(
            color: Colors.white,
            elevation: 1,
            margin: EdgeInsets.zero,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          inputDecorationTheme: baseTheme.inputDecorationTheme.copyWith(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
            ),
          ),
          listTileTheme: baseTheme.listTileTheme.copyWith(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          dividerTheme: baseTheme.dividerTheme.copyWith(
            color: colorScheme.outlineVariant,
            thickness: 1,
            space: 32,
          ),
          snackBarTheme: baseTheme.snackBarTheme.copyWith(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          navigationBarTheme: baseTheme.navigationBarTheme.copyWith(
            height: 68,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            surfaceTintColor: Colors.white,
          ),
        ),
        routerConfig: _router,
      ),
    );
  }
}
