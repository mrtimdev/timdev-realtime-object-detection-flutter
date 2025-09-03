import 'dart:ui';

class DetectionResult {
  final String label;
  final double confidence;
  final Rect rect;
  final String dominantColor;

  DetectionResult({
    required this.label,
    required this.confidence,
    required this.rect,
    this.dominantColor = 'Unknown',
  });

  factory DetectionResult.fromMap(Map<dynamic, dynamic> map) {
    return DetectionResult(
      label: _getString(map['detectedClass']) ?? 'Unknown',
      confidence: _getDouble(map['confidenceInClass']) ?? 0.0,
      rect: Rect.fromLTWH(
        _getDouble(map['rect']?['x']) ?? 0,
        _getDouble(map['rect']?['y']) ?? 0,
        _getDouble(map['rect']?['w']) ?? 0,
        _getDouble(map['rect']?['h']) ?? 0,
      ),
    );
  }

  static String? _getString(dynamic value) {
    if (value is String) return value;
    if (value != null) return value.toString();
    return null;
  }

  static double? _getDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class DetectionHistoryItem {
  final String imagePath;
  final List<DetectionResult> detections;
  final DateTime timestamp;
  final String modelUsed;
  final Map<String, int> objectCounts;
  final Map<String, int> colorCounts;

  DetectionHistoryItem({
    required this.imagePath,
    required this.detections,
    required this.timestamp,
    required this.modelUsed,
    required this.objectCounts,
    required this.colorCounts,
  });
}