import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:universal_io/io.dart';

enum LlmErrorType {
  auth,
  rateLimit,
  network,
  invalidRequest,
  invalidResponse,
  unknown,
}

class LlmServiceException implements Exception {
  final LlmErrorType type;
  final String userMessage;
  final String debugMessage;

  const LlmServiceException({
    required this.type,
    required this.userMessage,
    required this.debugMessage,
  });

  @override
  String toString() => userMessage;
}

class LlmService {
  final Dio _dio;
  final String baseUrl;
  final String apiKey;
  final String modelName;

  LlmService({
    required this.baseUrl,
    required this.apiKey,
    required this.modelName,
  }) : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ));

  /// Sends a text-only prompt to the LLM.
  Future<String> analyzeText({
    required String systemPrompt,
    required String userContent,
    double temperature = 0.7,
  }) async {
    try {
      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': modelName,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userContent},
          ],
          'temperature': temperature,
        },
      );

      return response.data['choices'][0]['message']['content'] ?? '';
    } on DioException catch (e) {
      throw _mapDioError(e, action: '文本分析');
    } catch (e) {
      throw LlmServiceException(
        type: LlmErrorType.unknown,
        userMessage: '文本分析失败，请稍后重试。',
        debugMessage: 'Failed to analyze text: $e',
      );
    }
  }

  /// Sends a multimodal prompt (text + image) to the LLM.
  /// [imageUrl] should be a local file path.
  Future<String> analyzeImage({
    required String systemPrompt,
    required String userContent,
    required String imageUrl,
    double temperature = 0.5,
  }) async {
    try {
      final imageBytes = await File(imageUrl).readAsBytes();
      String base64Image = base64Encode(imageBytes);
      
      // Basic check for image type, can be improved.
      String imageType = imageUrl.split('.').last;
      if (imageType == 'jpg') imageType = 'jpeg';


      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': modelName, // Ensure the model supports vision (e.g. gpt-4o)
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': userContent},
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/$imageType;base64,$base64Image'
                  }
                }
              ]
            },
          ],
          'temperature': temperature,
          // Add max_tokens for vision models as they can be verbose
          'max_tokens': 1024,
        },
      );

      return response.data['choices'][0]['message']['content'] ?? '';
    } on DioException catch (e) {
      throw _mapDioError(e, action: '图像分析');
    } catch (e) {
      throw LlmServiceException(
        type: LlmErrorType.unknown,
        userMessage: '图像分析失败，请稍后重试。',
        debugMessage: 'Failed to analyze image: $e',
      );
    }
  }

  /// Specialized method for chat completion with JSON mode forced (if supported).
  Future<Map<String, dynamic>> generateJson({
    required String systemPrompt,
    required String contextData,
  }) async {
    try {
      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': modelName,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': contextData},
          ],
          'response_format': {'type': 'json_object'}, // OpenAI specific
          'temperature': 0.2, // Lower temp for deterministic JSON
        },
      );

      final content = response.data['choices'][0]['message']['content'];
      if (content is! String || content.trim().isEmpty) {
        throw const LlmServiceException(
          type: LlmErrorType.invalidResponse,
          userMessage: '模型返回为空，无法生成角色卡 JSON。',
          debugMessage: 'LLM returned empty/non-string content in JSON generation.',
        );
      }

      try {
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        throw const LlmServiceException(
          type: LlmErrorType.invalidResponse,
          userMessage: '模型返回的 JSON 结构不正确，请重试。',
          debugMessage: 'LLM JSON content is not an object.',
        );
      } on FormatException catch (e) {
        throw LlmServiceException(
          type: LlmErrorType.invalidResponse,
          userMessage: '模型返回的内容不是合法 JSON，请重试或降低模型温度。',
          debugMessage: 'Failed to decode JSON: $e',
        );
      }
    } on DioException catch (e) {
      throw _mapDioError(e, action: 'JSON生成');
    } on LlmServiceException {
      rethrow;
    } catch (e) {
      throw LlmServiceException(
        type: LlmErrorType.unknown,
        userMessage: '生成角色卡失败，请稍后重试。',
        debugMessage: 'Failed to generate JSON: $e',
      );
    }
  }

  LlmServiceException _mapDioError(
    DioException e, {
    required String action,
  }) {
    final statusCode = e.response?.statusCode;
    final responseBody = e.response?.data?.toString() ?? '';
    final detail = '${e.type} | status=$statusCode | body=$responseBody';

    if (statusCode == 401 || statusCode == 403 || responseBody.contains('invalid_api_key')) {
      return LlmServiceException(
        type: LlmErrorType.auth,
        userMessage: '$action失败：API Key 无效或无权限，请检查设置。',
        debugMessage: detail,
      );
    }

    if (statusCode == 429) {
      return LlmServiceException(
        type: LlmErrorType.rateLimit,
        userMessage: '$action失败：请求过于频繁或额度不足，请稍后重试。',
        debugMessage: detail,
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return LlmServiceException(
        type: LlmErrorType.network,
        userMessage: '$action失败：网络连接异常，请检查网络和 Base URL。',
        debugMessage: detail,
      );
    }

    if (statusCode == 400) {
      return LlmServiceException(
        type: LlmErrorType.invalidRequest,
        userMessage: '$action失败：请求参数有误，请检查模型名和输入内容。',
        debugMessage: detail,
      );
    }

    return LlmServiceException(
      type: LlmErrorType.unknown,
      userMessage: '$action失败：服务暂不可用，请稍后重试。',
      debugMessage: detail,
    );
  }
}