import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:universal_io/io.dart';
import '../database/app_database.dart';
import '../repositories/project_repository.dart';
import '../services/llm_service.dart';

// Provider to hold a stream of processing logs
final processingLogProvider = StateProvider<String>((ref) => 'Initializing...');

// Provider for the NovelProcessor service
final novelProcessorProvider = Provider<NovelProcessor>((ref) {
  return NovelProcessor(ref);
});

/// A service dedicated to processing novel (.txt) files.
class NovelProcessor {
  final Ref _ref;
  NovelProcessor(this._ref);

  /// Reads a text file, splits it into chunks, and orchestrates the analysis.
  Future<void> process(String projectId, String sourceId, String filePath) async {
    final llmService = _ref.read(llmServiceProvider);
    final projectRepo = _ref.read(projectRepositoryProvider);
    final log = _ref.read(processingLogProvider.notifier);

    try {
      final sourceFile = File(filePath);
      if (!await sourceFile.exists()) {
        throw Exception('小说文件不存在：$filePath');
      }

      log.state = 'Reading novel file...';
      final content = await sourceFile.readAsString();
      
      log.state = 'Splitting text into manageable chunks...';
      final chunks = _splitText(content, chunkSize: 2000, overlap: 200);

      final systemPrompt = await _loadSystemPrompt();
      final List<String> summaries = [];

      for (int i = 0; i < chunks.length; i++) {
        final chunk = chunks[i];
        log.state = 'Analyzing chunk ${i + 1}/${chunks.length}...';
        
        final summary = await llmService.analyzeText(
          systemPrompt: systemPrompt,
          userContent: 'Analyze the following text segment:\n\n$chunk',
        );

        summaries.add(summary);
        
        log.state = 'Saving analysis for chunk ${i + 1}...';
        await projectRepo.addAnalysisChunk(
          sourceId: sourceId,
          index: i,
          content: chunk,
          summary: summary,
        );
      }

      log.state = 'Aggregating all summaries...';
      await _generateMarkdownFiles(projectId, summaries);

      log.state = 'Processing complete!';

    } catch (e) {
      log.state = 'An error occurred: $e';
      // Re-throw to be caught by the UI layer if needed
      rethrow;
    }
  }
  
  Future<String> _loadSystemPrompt() async {
    try {
      return await rootBundle.loadString('lib/prompts/novel_analysis_prompt.txt');
    } catch (e) {
      try {
        return await File('lib/prompts/novel_analysis_prompt.txt').readAsString();
      } catch (_) {
        print('Could not load prompt file, using default. Error: $e');
        return 'You are an expert character analyst. Summarize the key events, character actions, and dialogue in the provided text segment.';
      }
    }
  }

  Future<void> _generateMarkdownFiles(String projectId, List<String> summaries) async {
    final tempDir = await getTemporaryDirectory();
    final projectDir = Directory(p.join(tempDir.path, projectId));
    await projectDir.create(recursive: true);

    // File A: Detailed - Just a concatenation of all summaries
    final detailedContent = summaries.map((s, ) => '## Chunk Analysis\n\n$s').join('\n\n---\n\n');
    final fileA = File(p.join(projectDir.path, 'detailed_analysis.md'));
    await fileA.writeAsString(detailedContent);

    // File B: Summary (for now, a simple concatenation as well, can be improved with another LLM call)
    final summaryContent = "# Character Summary\n\n" + summaries.join('\n\n');
    final fileB = File(p.join(projectDir.path, 'summary.md'));
    await fileB.writeAsString(summaryContent);
    
    // In a real app, we would save these file paths to the database.
  }

  List<String> _splitText(String text, {required int chunkSize, required int overlap}) {
    if (text.length <= chunkSize) return [text];
    final chunks = <String>[];
    int start = 0;
    while (start < text.length) {
      int end = start + chunkSize;
      if (end > text.length) end = text.length;
      chunks.add(text.substring(start, end));
      start += chunkSize - overlap;
      if (start >= text.length) break;
    }
    return chunks;
  }
}