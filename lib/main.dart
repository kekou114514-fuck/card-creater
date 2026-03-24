import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/app_providers.dart';
import 'screens/project_list_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/create_project_screen.dart';
import 'screens/processing_screen.dart';
import 'screens/editor_screen.dart';

void main() {
  runApp(
    // Enable Riverpod for the entire application
    const ProviderScope(
      child: SoulForgeBootstrap(),
    ),
  );
}

class SoulForgeBootstrap extends ConsumerStatefulWidget {
  const SoulForgeBootstrap({super.key});

  @override
  ConsumerState<SoulForgeBootstrap> createState() => _SoulForgeBootstrapState();
}

class _SoulForgeBootstrapState extends ConsumerState<SoulForgeBootstrap> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initSettings();
    });
  }

  Future<void> _initSettings() async {
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      ref.read(llmBaseUrlProvider.notifier).state =
          prefs.getString('llm_base_url') ?? ref.read(llmBaseUrlProvider);
      ref.read(llmApiKeyProvider.notifier).state =
          prefs.getString('llm_api_key') ?? ref.read(llmApiKeyProvider);
      ref.read(llmModelNameProvider.notifier).state =
          prefs.getString('llm_model_name') ?? ref.read(llmModelNameProvider);
    } catch (_) {
      // Keep default values when persisted settings are unavailable.
    }

    if (!mounted) return;
    setState(() {
      _initialized = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return const SoulForgeApp();
  }
}

/// The main application router.
final _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const ProjectListScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/create_project',
      builder: (context, state) => const CreateProjectScreen(),
    ),
    GoRoute(
      path: '/processing/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ProcessingScreen(projectId: projectId);
      },
    ),
    GoRoute(
      path: '/editor/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return EditorScreen(projectId: projectId);
      },
    ),
  ],
);

class SoulForgeApp extends StatelessWidget {
  const SoulForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SoulForge',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F1220),
        cardTheme: const CardThemeData(
          color: Color(0xFF171A2B),
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            side: BorderSide(color: Color(0xFF2B3050)),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFF171A2B),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF2B3050)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF2B3050)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF7C4DFF)),
          ),
        ),
      ),
      routerConfig: _router,
    );
  }
}