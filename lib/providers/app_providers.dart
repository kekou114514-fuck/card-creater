import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../services/llm_service.dart';
import '../services/video_processor.dart';

// Database Provider
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

// Shared Preferences Provider (Async)
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) async {
  return await SharedPreferences.getInstance();
});

// Video Processor Provider
final videoProcessorProvider = Provider<VideoProcessor>((ref) {
  return VideoProcessor();
});

// LLM Settings Providers
final llmBaseUrlProvider = StateProvider<String>((ref) => 'https://api.openai.com/v1');
final llmApiKeyProvider = StateProvider<String>((ref) => '');
final llmModelNameProvider = StateProvider<String>((ref) => 'gpt-4o');

// LLM Service Provider
final llmServiceProvider = Provider<LlmService>((ref) {
  final baseUrl = ref.watch(llmBaseUrlProvider);
  final apiKey = ref.watch(llmApiKeyProvider);
  final modelName = ref.watch(llmModelNameProvider);

  if (apiKey.isEmpty) {
    // Return a dummy service or handle error gracefully in UI if key is missing
    // For now, we allow creation but calls will fail if not set
  }

  return LlmService(
    baseUrl: baseUrl,
    apiKey: apiKey,
    modelName: modelName,
  );
});