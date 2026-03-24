import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _baseUrlController;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelNameController;

  @override
  void initState() {
    super.initState();
    _baseUrlController = TextEditingController(
      text: ref.read(llmBaseUrlProvider),
    );
    _apiKeyController = TextEditingController(
      text: ref.read(llmApiKeyProvider),
    );
    _modelNameController = TextEditingController(
      text: ref.read(llmModelNameProvider),
    );
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    if (!mounted) return;

    _baseUrlController.text = prefs.getString('llm_base_url') ?? _baseUrlController.text;
    _apiKeyController.text = prefs.getString('llm_api_key') ?? _apiKeyController.text;
    _modelNameController.text = prefs.getString('llm_model_name') ?? _modelNameController.text;

    // Keep runtime providers in sync with persisted values.
    ref.read(llmBaseUrlProvider.notifier).state = _baseUrlController.text;
    ref.read(llmApiKeyProvider.notifier).state = _apiKeyController.text;
    ref.read(llmModelNameProvider.notifier).state = _modelNameController.text;
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelNameController.dispose();
    super.dispose();
  }

  void _saveSettings() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setString('llm_base_url', _baseUrlController.text);
    await prefs.setString('llm_api_key', _apiKeyController.text);
    await prefs.setString('llm_model_name', _modelNameController.text);

    // Update riverpod state
    ref.read(llmBaseUrlProvider.notifier).state = _baseUrlController.text;
    ref.read(llmApiKeyProvider.notifier).state = _apiKeyController.text;
    ref.read(llmModelNameProvider.notifier).state = _modelNameController.text;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('设置已保存！')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'API 设置',
      current: AppNavItem.settings,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.openai.com/v1',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _apiKeyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'sk-xxxxxxxx',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _modelNameController,
              decoration: const InputDecoration(
                labelText: 'Model Name',
                hintText: 'gpt-4o',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveSettings,
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }
}