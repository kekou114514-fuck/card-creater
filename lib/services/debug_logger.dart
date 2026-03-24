import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:universal_io/io.dart';

class DebugLogger {
  static Future<String> logError({
    required String scope,
    required Object error,
    StackTrace? stackTrace,
    Map<String, dynamic>? context,
  }) async {
    final dir = await getTemporaryDirectory();
    final logPath = p.join(dir.path, 'soulforge_debug.log');
    final file = File(logPath);
    if (!await file.exists()) {
      await file.create(recursive: true);
    }

    final payload = <String, dynamic>{
      'time': DateTime.now().toIso8601String(),
      'scope': scope,
      'error': error.toString(),
      'stackTrace': stackTrace?.toString(),
      'context': context ?? <String, dynamic>{},
    };

    await file.writeAsString('${jsonEncode(payload)}\n', mode: FileMode.append);
    return logPath;
  }
}
