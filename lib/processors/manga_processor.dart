import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:universal_io/io.dart';
import '../repositories/project_repository.dart';
import '../services/llm_service.dart';
import 'novel_processor.dart'; // To access the log provider

// Provider for the MangaProcessor service
final mangaProcessorProvider = Provider<MangaProcessor>((ref) {
  return MangaProcessor(ref);
});

/// A service dedicated to processing manga (image files).
class MangaProcessor {
  final Ref _ref;
  MangaProcessor(this._ref);

  /// Iterates through image files, analyzes them, and generates markdown.
  /// For now, we assume `filePath` is a placeholder and we need to get the list of files from the DB
  /// or another source. A better implementation would handle multiple files from the start.
  Future<void> process(String projectId, String sourceId, List<String> imagePaths) async {
    final llmService = _ref.read(llmServiceProvider);
    final projectRepo = _ref.read(projectRepositoryProvider);
    final log = _ref.read(processingLogProvider.notifier);

    // Ensure the model used supports vision. This should be configured in settings.
    final modelName = _ref.read(llmModelNameProvider);
    if (!modelName.contains('vision') && !modelName.contains('4o')) {
       log.state = 'Error: The selected LLM ($modelName) does not seem to support vision. Please use a model like "gpt-4-vision-preview" or "gpt-4o".';
       return;
    }

    try {
      final systemPrompt = "You are a manga analysis expert. Describe the scene, characters, actions, and translate any text in the provided image. Focus on details relevant to character development.";
      final List<String> summaries = [];

      for (int i = 0; i < imagePaths.length; i++) {
        final imagePath = imagePaths[i];
        if (!await File(imagePath).exists()) {
          throw Exception('图片文件不存在：$imagePath');
        }

        log.state = 'Analyzing image ${i + 1}/${imagePaths.length}...';
        
        // This assumes llmService.analyzeImage can take a file path
        final summary = await llmService.analyzeImage(
          systemPrompt: systemPrompt,
          userContent: 'Analyze this manga page.',
          imageUrl: imagePath,
        );

        summaries.add('Page ${i+1} Analysis:\n$summary');
        
        log.state = 'Saving analysis for image ${i + 1}...';
        await projectRepo.addAnalysisChunk(
          sourceId: sourceId,
          index: i,
          content: imagePath, // Store image path as content
          summary: summary,
        );
      }

      log.state = 'Aggregating all summaries...';
      await _generateMarkdownFiles(projectId, summaries);

      log.state = 'Processing complete!';

    } catch (e) {
      log.state = 'An error occurred: $e';
      rethrow;
    }
  }

  // This is duplicated from NovelProcessor. It could be moved to a shared utility.
  Future<void> _generateMarkdownFiles(String projectId, List<String> summaries) async {
    final tempDir = await getTemporaryDirectory();
    final projectDir = Directory(p.join(tempDir.path, projectId));
    await projectDir.create(recursive: true);

    final detailedContent = summaries.join('\n\n---\n\n');
    final fileA = File(p.join(projectDir.path, 'detailed_analysis.md'));
    await fileA.writeAsString(detailedContent);

    final summaryContent = "# Character Summary from Images\n\n" + summaries.join('\n\n');
    final fileB = File(p.join(projectDir.path, 'summary.md'));
    await fileB.writeAsString(summaryContent);
  }
}