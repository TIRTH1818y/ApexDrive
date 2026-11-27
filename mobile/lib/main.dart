// lib/main.dart
// ApexDrive — Universal PC Gamepad & Controller application entry point.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/providers.dart';
import 'theme/app_theme.dart';
import 'features/gameplay/gameplay_screen.dart';
import 'features/editor/editor_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/home/preset_gallery_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/common/app_notification_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // On app launch, allow natural device orientations with edge-to-edge UI
  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  } catch (_) {}

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ApexDriveApp(),
    ),
  );
}

// ── Global Orientation Observer ───────────────────────────────────────────────
class _OrientationNavigatorObserver extends NavigatorObserver {
  void _syncOrientation(Route<dynamic>? route) {
    // Only PageRoutes dictate screen orientation. Dialogs, menus, and bottom
    // sheets (PopupRoute) must preserve the underlying page's orientation lock!
    if (route is! PageRoute) return;

    final name = route.settings.name ?? '';
    // Gamepad controller (/drive) and Layout Editor (/editor) strictly horizontal
    if (name == 'drive' ||
        name == '/drive' ||
        name == 'editor' ||
        name == '/editor') {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      // Home, Settings, Dashboard and all other screens support both portrait and landscape
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _syncOrientation(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _syncOrientation(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _syncOrientation(newRoute);
  }
}

// ── Router ─────────────────────────────────────────────────────────────────────
GoRouter _createRouter(bool showOnboarding) => GoRouter(
      initialLocation: showOnboarding ? '/onboarding' : '/home',
      observers: [_OrientationNavigatorObserver()],
      routes: [
        GoRoute(
          path: '/onboarding',
          name: 'onboarding',
          builder: (ctx, state) => OnboardingScreen(
            isReplay: state.uri.queryParameters['replay'] == '1',
          ),
        ),
        GoRoute(
          path: '/home',
          name: 'home',
          builder: (ctx, state) => const PresetGalleryScreen(),
        ),
        GoRoute(
          path: '/drive',
          name: 'drive',
          builder: (ctx, state) => GameplayScreen(
            layoutId: state.uri.queryParameters['layoutId'],
          ),
        ),
        GoRoute(
          path: '/editor',
          name: 'editor',
          builder: (ctx, state) => EditorScreen(
            layoutId: state.uri.queryParameters['layoutId'],
          ),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (ctx, state) {
            final tab =
                int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
            return SettingsScreen(initialTab: tab);
          },
        ),
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (ctx, state) => const FullDashboardScreen(),
        ),
      ],
      redirect: (ctx, state) {
        if (state.uri.path == '/') {
          return showOnboarding ? '/onboarding' : '/home';
        }
        return null;
      },
    );

// ── App ────────────────────────────────────────────────────────────────────────
class ApexDriveApp extends ConsumerStatefulWidget {
  const ApexDriveApp({super.key});

  @override
  ConsumerState<ApexDriveApp> createState() => _ApexDriveAppState();
}

class _ApexDriveAppState extends ConsumerState<ApexDriveApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final initialSettings = ref.read(settingsProvider);
    _router = _createRouter(!initialSettings.hasCompletedOnboarding);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'ApexDrive',
      theme: AppTheme.themeFor(settings.appThemeMode),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return AppNotificationOverlay(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
