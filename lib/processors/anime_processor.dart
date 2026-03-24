import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:universal_io/io.dart';
import '../repositories/project_repository.dart';
import '../services/llm_service.dart';
import '../services/video_processor.dart';
import 'novel_processor.dart'; // To access the log provider

// Provider for the AnimeProcessor service
final animeProcessorProvider = Provider<AnimeProcessor>((ref) {
  return AnimeProcessor(ref);
});

/// A service dedicated to processing video (anime) files.
class AnimeProcessor {
  final Ref _ref;
  AnimeProcessor(this._ref);

  Future<void> process(String projectId, String sourceId, String videoPath) async {
    final videoProcessor = _ref.read(videoProcessorProvider);
    final llmService = _ref.read(llmServiceProvider);
    final projectRepo = _ref.read(projectRepositoryProvider);
    final log = _ref.read(processingLogProvider.notifier);

    try {
      if (!await File(videoPath).exists()) {
        throw Exception('视频文件不存在：$videoPath');
      }

      // 1. Extract subtitles
      log.state = 'Extracting subtitles...';
      final srtPath = await videoProcessor.extractSubtitles(videoPath);
      if (srtPath == null) {
        throw Exception('Could not extract subtitles from the video.');
      }

      // 2. Parse subtitles
      log.state = 'Parsing subtitle data...';
      final subtitles = await videoProcessor.parseSrt(srtPath);
      if (subtitles.isEmpty) {
        throw Exception('Subtitle file is empty or could not be parsed.');
      }
      
      // 3. Select keyframes (e.g., one every 20 subtitles)
      log.state = 'Selecting key moments from subtitles...';
      final List<SubtitleEntry> keySubtitles = [];
      for (int i = 0; i < subtitles.length; i += 20) {
        keySubtitles.add(subtitles[i]);
      }
      final timestamps = keySubtitles.map((s) => s.startTime).toList();

      // 4. Extract keyframe images
      log.state = 'Extracting ${timestamps.length} keyframes from video...';
      final tempDir = await getTemporaryDirectory();
      final outputDir = Directory(p.join(tempDir.path, projectId, 'frames'));
      await outputDir.create(recursive: true);
      final framePaths = await videoProcessor.extractKeyframes(videoPath, timestamps, outputDir.path);

      // 5. Analyze each (subtitle, frame) pair
      final List<String> summaries = [];
      for (int i = 0; i < framePaths.length; i++) {
        final framePath = framePaths[i];
        final subtitle = keySubtitles[i];
        log.state = 'Analyzing frame ${i + 1}/${framePaths.length} with subtitles...';

        final userPrompt = "At timestamp ${subtitle.startTime}, the following subtitle appears: \"${subtitle.text}\". Analyze the attached image in this context for character details, expressions, and actions.";

        final summary = await llmService.analyzeImage(
          systemPrompt: "You are an expert anime analyst. Your task is to analyze a video frame in the context of its corresponding subtitle.",
          userContent: userPrompt,
          imageUrl: framePath,
        );

        summaries.add('Timestamp ${subtitle.startTime}:\n${summary}');
        
        await projectRepo.addAnalysisChunk(
          sourceId: sourceId,
          index: i,
          content: framePath, // Store frame path
          summary: summary,
          // We could store the subtitle text in the 'extractedData' field if needed
        );
      }

      // 6. Generate markdown
      log.state = 'Generating final analysis documents...';
      await _generateMarkdownFiles(projectId, summaries);

      log.state = 'Processing complete!';

    } catch (e) {
      log.state = 'An error occurred during video processing: $e';
      rethrow;
    }
  }

  // This is duplicated. Should be moved to a shared utility.
  Future<void> _generateMarkdownFiles(String projectId, List<String> summaries) async {
    final tempDir = await getTemporaryDirectory();
    final projectDir = Directory(p.join(tempDir.path, projectId));
    await projectDir.create(recursive: true);

    final detailedContent = summaries.join('\n\n---\n\n');
    final fileA = File(p.join(projectDir.path, 'detailed_analysis.md'));
    await fileA.writeAsString(detailedContent);

    final summaryContent = "# Character Summary from Video\n\n" + summaries.join('\n\n');
    final fileB = File(p.join(projectDir.path, 'summary.md'));
    await fileB.writeAsString(summaryContent);
  }
}