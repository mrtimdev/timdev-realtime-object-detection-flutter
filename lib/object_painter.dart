import 'package:flutter/material.dart';
import 'models.dart';

class ObjectPainter extends CustomPainter {
  final List<DetectionResult> detections;
  final Size imageSize;
  final Size screenSize;
  final bool showLabels;
  final bool showColorInfo;

  ObjectPainter({
    required this.detections,
    required this.imageSize,
    required this.screenSize,
    this.showLabels = true,
    this.showColorInfo = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = screenSize.width / imageSize.width;
    final scaleY = screenSize.height / imageSize.height;

    for (var detection in detections) {
      final rect = Rect.fromLTWH(
        detection.rect.left * scaleX,
        detection.rect.top * scaleY,
        detection.rect.width * scaleX,
        detection.rect.height * scaleY,
      );

      // Draw bounding box
      final paint = Paint()
        ..color = _getColorForLabel(detection.label)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0;

      canvas.drawRect(rect, paint);

      if (showLabels) {
        String labelText = '${detection.label} ${(detection.confidence * 100).toStringAsFixed(0)}%';
        
        if (showColorInfo && detection.dominantColor != 'Unknown') {
          labelText += '\n${detection.dominantColor}';
        }

        final textPainter = TextPainter(
          text: TextSpan(
            text: labelText,
            style: TextStyle(
              color: Colors.white,
              fontSize: showColorInfo ? 10 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();

        final backgroundRect = Rect.fromLTWH(
          rect.left,
          rect.top - textPainter.height,
          textPainter.width + 8,
          textPainter.height,
        );

        final backgroundPaint = Paint()
          ..color = _getColorForLabel(detection.label).withOpacity(0.7);
        
        canvas.drawRect(backgroundRect, backgroundPaint);
        textPainter.paint(canvas, Offset(rect.left + 4, rect.top - textPainter.height));
      }
    }
  }

  Color _getColorForLabel(String label) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
      Colors.cyan,
      Colors.yellow,
      Colors.lime,
      Colors.indigo,
      Colors.brown,
    ];
    
    final index = label.hashCode % colors.length;
    return colors[index];
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}