import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:soulforge/repositories/project_repository.dart';
import 'package:soulforge/services/llm_service.dart';
import 'package:soulforge/processors/novel_processor.dart';

class EditorScreen extends ConsumerStatefulWidget {
  final String projectId;
  const EditorScreen({super.key, required this.projectId});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  late final TextEditingController _detailedController;
  late final TextEditingController _summaryController;

  @override
  void initState() {
    super.initState();
    _detailedController = TextEditingController();
    _summaryController = TextEditingController();
    _loadContent();
  }

  Future<void> _loadContent() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final projectDir = Directory(p.join(tempDir.path, widget.projectId));

      final fileA = File(p.join(projectDir.path, 'detailed_analysis.md'));
      final fileB = File(p.join(projectDir.path, 'summary.md'));

      if (await fileA.exists()) {
        _detailedController.text = await fileA.readAsString();
      } else {
        _detailedController.text = '# 详细分析文件未找到';
      }

      if (await fileB.exists()) {
        _summaryController.text = await fileB.readAsString();
      } else {
        _summaryController.text = '# 摘要文件未找到';
      }
    } catch (e) {
      _detailedController.text = '# 加载文件时出错:\n$e';
      _summaryController.text = '# 加载文件时出错:\n$e';
    }
  }

  @override
  void dispose() {
    _detailedController.dispose();
    _summaryController.dispose();
    super.dispose();
  }
  
  Future<String> _loadCardGenPrompt() async {
    try {
      return await rootBundle.loadString('lib/prompts/character_card_generation_prompt.txt');
    } catch (e) {
      try {
        return await File('lib/prompts/character_card_generation_prompt.txt').readAsString();
      } catch (_) {
        return 'You are an expert at creating Tavern V2 character cards. Create a valid JSON object based on the user-provided analysis.';
      }
    }
  }

  void _generateFinalCard() async {
    final log = ref.read(processingLogProvider.notifier);
    final llm = ref.read(llmServiceProvider);
    final repo = ref.read(projectRepositoryProvider);
    
    final detailedAnalysis = _detailedController.text;
    final summary = _summaryController.text;

    if (detailedAnalysis.isEmpty || summary.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('错误：分析文档不能为空！')),
      );
      return;
    }

    log.state = 'Generating final character card...';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(log.state)),
    );

    try {
      final systemPrompt = await _loadCardGenPrompt();
      final contextData = "## Detailed Analysis\n$detailedAnalysis\n\n## Summary\n$summary";

      final jsonData = await llm.generateJson(
        systemPrompt: systemPrompt,
        contextData: contextData,
      );

      await repo.updateCharacterCard(
        projectId: widget.projectId,
        jsonData: jsonData,
      );
      
      log.state = 'Character card saved successfully!';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('角色卡已成功保存！')),
        );
        // Go back to the home screen to see the updated card.
        context.go('/');
      }

    } catch (e) {
      final errorMsg = 'Failed to generate final card: $e';
      log.state = errorMsg;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('编辑角色分析 (ID: ${widget.projectId})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _generateFinalCard,
            tooltip: '生成最终角色卡',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    controller: _detailedController,
                    maxLines: null,
                    expands: true,
                    decoration: const InputDecoration(
                      labelText: '详细分析 (File A)',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(
                    controller: _summaryController,
                    maxLines: null,
                    expands: true,
                    decoration: const InputDecoration(
                      labelText: '精简总结 (File B)',
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}