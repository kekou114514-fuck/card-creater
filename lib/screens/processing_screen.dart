import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:soulforge/models/project_source.dart';
import 'package:soulforge/processors/anime_processor.dart';
import 'package:soulforge/processors/manga_processor.dart';
import 'package:soulforge/processors/novel_processor.dart';
import 'package:soulforge/repositories/project_repository.dart';
import 'package:soulforge/services/debug_logger.dart';
import 'package:soulforge/services/llm_service.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ProcessingScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  bool _isProcessing = false;
  bool _hasError = false;
  String? _errorMessage;
  String? _diagnosticDetails;

  @override
  void initState() {
    super.initState();
    // Start processing shortly after the widget is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startProcessing();
    });
  }

  Future<void> _startProcessing() async {
    if (_isProcessing) return;
    if (mounted) {
      setState(() {
        _isProcessing = true;
        _hasError = false;
        _errorMessage = null;
        _diagnosticDetails = null;
      });
    }

    ref.read(processingLogProvider.notifier).state = '准备开始处理...';

    final repo = ref.read(projectRepositoryProvider);
    final source = await repo.getProjectSource(widget.projectId);
    final filePaths = GoRouterState.of(context).extra as List<String>?;

    if (source == null) {
      final message = '错误：找不到项目源文件。';
      ref.read(processingLogProvider.notifier).state = message;
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _hasError = true;
          _errorMessage = message;
        });
      }
      return;
    }
    
    try {
      switch (source.type) {
        case SourceType.novel:
          await ref.read(novelProcessorProvider).process(widget.projectId, source.id, source.filePath);
          break;
        case SourceType.manga:
          final imagePaths = filePaths ??
              (source.metadata['allFilePaths'] is List
                  ? (source.metadata['allFilePaths'] as List).whereType<String>().toList()
                  : <String>[]);
          if (imagePaths.isEmpty) {
            throw Exception('漫画处理需要图片列表，请重新创建项目并选择图片文件。');
          }
          await ref.read(mangaProcessorProvider).process(widget.projectId, source.id, imagePaths);
          break;
        case SourceType.anime:
           await ref.read(animeProcessorProvider).process(widget.projectId, source.id, source.filePath);
          break;
      }

      await repo.markSourceProcessed(source.id);
      await repo.updateProjectDescription(
        projectId: widget.projectId,
        description: '分析完成，等待生成最终角色卡。',
      );
    } catch (e, st) {
      final friendlyError = _toUserFriendlyError(e);
      final logPath = await DebugLogger.logError(
        scope: 'ProcessingScreen._startProcessing',
        error: e,
        stackTrace: st,
        context: {
          'projectId': widget.projectId,
          'sourceId': source.id,
          'sourceType': source.type.name,
          'sourceFilePath': source.filePath,
          'friendlyError': friendlyError,
        },
      );
      final diagnostic = _buildDiagnosticMessage(
        source: source,
        friendlyError: friendlyError,
        rawError: e,
        logPath: logPath,
      );
      try {
        await repo.updateProjectDescription(
          projectId: widget.projectId,
          description: '处理失败：$friendlyError',
        );
      } catch (_) {}
      // Error is already logged by the processor, or we can log it here
      final message = '处理失败: $friendlyError';
      if (mounted) {
        ref.read(processingLogProvider.notifier).state = message;
        setState(() {
          _isProcessing = false;
          _hasError = true;
          _errorMessage = message;
          _diagnosticDetails = diagnostic;
        });
      }
      // Don't navigate to editor on error.
      return;
    }

    // When processing is complete, navigate to the editor
    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
      // Replace the current screen with the editor screen
      context.go('/editor/${widget.projectId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final logMessage = ref.watch(processingLogProvider);

    final body = _hasError
        ? Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 56),
                const SizedBox(height: 16),
                Text(
                  _errorMessage ?? logMessage,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _startProcessing,
                  icon: const Icon(Icons.refresh),
                  label: const Text('重试'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _isProcessing ? null : () => context.go('/'),
                  icon: const Icon(Icons.home),
                  label: const Text('返回项目列表'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _diagnosticDetails == null
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: _diagnosticDetails!),
                          );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('诊断信息已复制到剪贴板')),
                          );
                        },
                  icon: const Icon(Icons.copy_all),
                  label: const Text('复制诊断信息'),
                ),
              ],
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                logMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(_hasError ? '处理失败' : '正在处理...'),
        automaticallyImplyLeading: false, // Prevent user from going back
      ),
      body: Center(
        child: body,
      ),
    );
  }

  String _toUserFriendlyError(Object e) {
    if (e is LlmServiceException) {
      return e.userMessage;
    }

    final raw = e.toString();
    final lower = raw.toLowerCase();

    if (lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('invalid_api_key')) {
      return 'API Key 无效或无权限，请在设置页面检查。';
    }

    if (lower.contains('429')) {
      return '请求过于频繁或余额不足，请稍后再试。';
    }

    if (lower.contains('socketexception') ||
        lower.contains('connection') ||
        lower.contains('timeout')) {
      return '网络连接异常，请检查网络和 Base URL。';
    }

    if (lower.contains('vision') ||
        lower.contains('image') ||
        lower.contains('does not seem to support vision')) {
      return '当前模型可能不支持图像分析，请改用支持视觉的模型（如 gpt-4o）。';
    }

    if (lower.contains('no such file') ||
        lower.contains('not found') ||
        raw.contains('不存在')) {
      return '素材文件不存在或路径无效，请重新选择文件。';
    }

    return raw;
  }

  String _buildDiagnosticMessage({
    required ProjectSource source,
    required String friendlyError,
    required Object rawError,
    required String logPath,
  }) {
    final lines = <String>[
      'SoulForge 处理诊断',
      'projectId: ${widget.projectId}',
      'sourceId: ${source.id}',
      'sourceType: ${source.type.name}',
      'sourceFilePath: ${source.filePath}',
      'friendlyError: $friendlyError',
      'rawError: $rawError',
      'logPath: $logPath',
      'time: ${DateTime.now().toIso8601String()}',
    ];
    return lines.join('\n');
  }
}