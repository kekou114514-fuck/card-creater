import 'package:ffmpeg_kit_flutter/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter/return_code.dart';
import 'package:flutter/services.dart';
import 'package:universal_io/io.dart';

/// Handles video processing tasks: extracting subtitles and keyframes.
class VideoProcessor {
  
  /// Extracts subtitles from a video file to an SRT file.
  /// Returns the path to the extracted subtitle file.
  Future<String?> extractSubtitles(String videoPath) async {
    final String srtPath = videoPath.replaceAll(RegExp(r'\.\w+$'), '.srt');
    
    // Command to extract the first subtitle stream (map 0:s:0)
    final String command = '-i "$videoPath" -map 0:s:0 "$srtPath" -y';
    final List<String> args = ['-i', videoPath, '-map', '0:s:0', srtPath, '-y'];

    if (await _runFfmpeg(command: command, args: args)) {
      print('Subtitle extraction successful: $srtPath');
      return srtPath;
    }

    print('Subtitle extraction failed.');
    // It's possible the video has no subtitles or format is incompatible.
    return null;
  }

  /// Extracts keyframes from the video at specified timestamps.
  /// [timestamps] is a list of seconds (e.g. [10.5, 30.0, 60.0]).
  /// Returns a list of paths to the extracted images.
  Future<List<String>> extractKeyframes(String videoPath, List<double> timestamps, String outputDir) async {
    List<String> extractedImages = [];

    // Ensure output directory exists
    final dir = Directory(outputDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Optimization: Instead of running FFmpeg for each frame, we can use a select filter 
    // or run a batch command. For simplicity here, we iterate.
    // A more efficient way for many frames: use 'select' filter with eq(t,SEC)
    
    for (int i = 0; i < timestamps.length; i++) {
      final double time = timestamps[i];
      final String outPath = '$outputDir/frame_${i}_${time.toStringAsFixed(2)}.jpg';
      
      // -ss before -i is faster seeking. -vframes 1 captures one frame.
      // -q:v 2 sets high quality (2-31, lower is better).
      final String command = '-ss $time -i "$videoPath" -vframes 1 -q:v 2 "$outPath" -y';
      final List<String> args = [
        '-ss',
        '$time',
        '-i',
        videoPath,
        '-vframes',
        '1',
        '-q:v',
        '2',
        outPath,
        '-y',
      ];

      if (await _runFfmpeg(command: command, args: args)) {
        extractedImages.add(outPath);
      } else {
        print('Failed to extract frame at $time');
      }
    }

    return extractedImages;
  }
  
  /// Parses an SRT file into a list of subtitle entries with start/end times and text.
  /// This is a simple parser helper.
  Future<List<SubtitleEntry>> parseSrt(String srtPath) async {
    final file = File(srtPath);
    if (!await file.exists()) return [];

    final lines = await file.readAsLines();
    List<SubtitleEntry> subtitles = [];
    
    // Very basic SRT parser logic
    // 1
    // 00:00:20,000 --> 00:00:24,400
    // Hello world
    
    String? currentTime;
    String currentText = '';
    
    // Regex for timestamp line: 00:00:20,000 --> 00:00:24,400
    final timeRegex = RegExp(r'(\d{2}:\d{2}:\d{2},\d{3}) --> (\d{2}:\d{2}:\d{2},\d{3})');

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) {
        if (currentTime != null && currentText.isNotEmpty) {
           // Parse start time to seconds for alignment
           final parts = currentTime.split(' --> ');
           final startSeconds = _parseTimestamp(parts[0]);
           
           subtitles.add(SubtitleEntry(
             startTime: startSeconds,
             text: currentText.trim(),
           ));
           
           currentTime = null;
           currentText = '';
        }
        continue;
      }

      if (int.tryParse(line) != null) continue; // Sequence number

      if (timeRegex.hasMatch(line)) {
        currentTime = line;
      } else {
        currentText += '$line ';
      }
    }

    // Handle the last subtitle block when the file doesn't end with a blank line.
    if (currentTime != null && currentText.isNotEmpty) {
      final parts = currentTime.split(' --> ');
      final startSeconds = _parseTimestamp(parts[0]);
      subtitles.add(
        SubtitleEntry(
          startTime: startSeconds,
          text: currentText.trim(),
        ),
      );
    }
    
    return subtitles;
  }

  double _parseTimestamp(String timestamp) {
    // 00:00:20,000 -> seconds
    final parts = timestamp.split(':');
    final secondsPart = parts[2].split(',');
    
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final s = int.parse(secondsPart[0]);
    final ms = int.parse(secondsPart[1]);
    
    return (h * 3600) + (m * 60) + s + (ms / 1000);
  }

  Future<bool> _runFfmpeg({
    required String command,
    required List<String> args,
  }) async {
    final kitSuccess = await _runFfmpegKit(command);
    if (kitSuccess == true) {
      return true;
    }

    // On Linux or plugin-missing scenarios, fallback to system ffmpeg.
    return await _runSystemFfmpeg(args);
  }

  Future<bool?> _runFfmpegKit(String command) async {
    try {
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();
      return ReturnCode.isSuccess(returnCode);
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _runSystemFfmpeg(List<String> args) async {
    try {
      final result = await Process.run('ffmpeg', args);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }
}

class SubtitleEntry {
  final double startTime;
  final String text;

  SubtitleEntry({required this.startTime, required this.text});
}