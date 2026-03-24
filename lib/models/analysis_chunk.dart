/// Represents a chunk of data (text or image) sent to LLM for analysis.
/// Used to store intermediate results before final character card generation.
class AnalysisChunk {
  final String id;
  final String sourceId;
  final int index;
  final String content; // Text snippet or path to image/frame
  final String? summary; // The AI generated summary for this chunk
  final Map<String, dynamic> extractedData; // Structured data extracted (e.g. traits found)

  AnalysisChunk({
    required this.id,
    required this.sourceId,
    required this.index,
    required this.content,
    this.summary,
    this.extractedData = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'source_id': sourceId,
      'chunk_index': index,
      'content': content,
      'summary': summary,
      'extracted_data': extractedData.toString(), // Simplify for SQLite
    };
  }
}