import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/unlock_controller.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/features/about/about_screen.dart';
import 'package:taremo/features/about/text_document_screen.dart';
import 'package:taremo/features/about/third_party_screen.dart';
import 'package:taremo/features/completion/complete_task_screen.dart';
import 'package:taremo/features/history/history_screen.dart';
import 'package:taremo/features/ladder/ladder_screen.dart';
import 'package:taremo/features/onboarding/onboarding_screen.dart';
import 'package:taremo/features/scanner/code_capture_screen.dart';
import 'package:taremo/features/scanner/scanner_screen.dart';
import 'package:taremo/features/settings/ladder/ladder_admin_screen.dart';
import 'package:taremo/features/settings/ladder/ladder_step_editor_screen.dart';
import 'package:taremo/features/settings/permissions/permissions_screen.dart';
import 'package:taremo/features/settings/security/security_screen.dart';
import 'package:taremo/features/settings/settings_screen.dart';
import 'package:taremo/features/settings/tasks/task_editor_screen.dart';
import 'package:taremo/features/settings/tasks/tasks_admin_screen.dart';
import 'package:taremo/features/task_list/task_list_screen.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// A page that slides up as a modal (editors), in the platform's style.
Page<void> _modal(GoRouterState state, Widget child) => isCupertino
    ? CupertinoPage(key: state.pageKey, fullscreenDialog: true, child: child)
    : MaterialPage(key: state.pageKey, fullscreenDialog: true, child: child);

/// All routes. Deep link from notifications: `/task/:id/complete`.
/// The screens behind the password.
const protectedLocations = [
  '/settings/tasks',
  '/settings/ladder',
  '/settings/security',
];

/// Whether [location] is one of [protectedLocations] or below one.
bool isProtectedLocation(String location) =>
    protectedLocations.any((p) => location == p || location.startsWith('$p/'));

final routerProvider = Provider<GoRouter>((ref) {
  /// Whether a protected screen may be shown now.
  bool mayShowProtected() =>
      ref.read(unlockProvider) ||
      // Unknown yet (first load): treat as protected.
      !(ref.read(hasPasswordProvider).value ?? true);

  final router = GoRouter(
    // A protected screen is only shown while Settings is unlocked. Settings
    // asks for the password before opening one (ensureUnlocked); this
    // catches every other way to get there.
    redirect: (context, state) =>
        isProtectedLocation(state.matchedLocation) && !mayShowProtected()
        ? '/settings'
        : null,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const TaskListScreen(),
        routes: [
          GoRoute(
            path: 'scan',
            builder: (context, state) => const ScannerScreen(),
          ),
          GoRoute(
            path: 'task/:id/complete',
            builder: (context, state) => CompleteTaskScreen(
              taskId: int.tryParse(state.pathParameters['id'] ?? ''),
            ),
          ),
          GoRoute(
            path: 'ladder',
            builder: (context, state) => const LadderScreen(),
          ),
          GoRoute(
            path: 'onboarding',
            pageBuilder: (context, state) =>
                _modal(state, const OnboardingScreen()),
          ),
          GoRoute(
            path: 'history',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'tasks',
                builder: (context, state) => const TasksAdminScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) =>
                        _modal(state, const TaskEditorScreen()),
                  ),
                  // Before ':id', which would match it too.
                  GoRoute(
                    path: 'scan',
                    builder: (context, state) => const CodeCaptureScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    pageBuilder: (context, state) => _modal(
                      state,
                      TaskEditorScreen(
                        taskId: int.tryParse(state.pathParameters['id'] ?? ''),
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'ladder',
                builder: (context, state) => const LadderAdminScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) =>
                        _modal(state, const LadderStepEditorScreen()),
                  ),
                  GoRoute(
                    path: ':id',
                    pageBuilder: (context, state) => _modal(
                      state,
                      LadderStepEditorScreen(step: state.extra as LadderStep?),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'security',
                builder: (context, state) => const SecurityScreen(),
              ),
              GoRoute(
                path: 'permissions',
                builder: (context, state) => const PermissionsScreen(),
              ),
              GoRoute(
                path: 'about',
                builder: (context, state) => const AboutScreen(),
                routes: [
                  GoRoute(
                    path: 'text',
                    builder: (context, state) => switch (state.extra) {
                      (final String title, final String asset) =>
                        TextDocumentScreen(title: title, asset: asset),
                      _ => throw StateError('Expected (title, asset) extra'),
                    },
                  ),
                  GoRoute(
                    path: 'third-party',
                    builder: (context, state) => const ThirdPartyScreen(),
                    routes: [
                      GoRoute(
                        path: 'license',
                        builder: (context, state) => switch (state.extra) {
                          final ThirdPartyLicense item => TextDocumentScreen(
                            title: item.name,
                            text: item.text,
                          ),
                          _ => throw StateError(
                            'Expected a ThirdPartyLicense extra',
                          ),
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  // When Settings locks (leaving Settings, the app going to the background)
  // while a protected screen is open, go back to Settings. The redirect does
  // not see screens opened with push, so check the top screen here.
  void closeProtectedScreen() {
    final top = router.routerDelegate.currentConfiguration.matches.lastOrNull;
    if (top != null &&
        isProtectedLocation(top.matchedLocation) &&
        !mayShowProtected()) {
      router.go('/settings');
    }
  }

  ref
    ..listen(unlockProvider, (_, _) => closeProtectedScreen())
    ..listen(hasPasswordProvider, (_, _) => closeProtectedScreen())
    ..onDispose(router.dispose);
  return router;
});
