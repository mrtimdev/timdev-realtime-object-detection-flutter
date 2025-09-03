import 'dart:typed_data';
import 'package:image/image.dart' as img;

class ColorDetector {
  static Map<String, int> detectDominantColors(Uint8List imageBytes, int sampleSize) {
    final image = img.decodeImage(imageBytes);
    if (image == null) return {};

    final Map<String, int> colorCounts = {};
    final int step = sampleSize;

    for (int y = 0; y < image.height; y += step) {
      for (int x = 0; x < image.width; x += step) {
        final pixel = image.getPixel(x, y);
        final colorName = _getColorName(pixel as int);
        colorCounts[colorName] = (colorCounts[colorName] ?? 0) + 1;
      }
    }

    return colorCounts;
  }

  static String _getColorName(int pixel) {
    // Extract RGB from ARGB int
    final r = (pixel >> 16) & 0xFF;
    final g = (pixel >> 8) & 0xFF;
    final b = (pixel) & 0xFF;

    // Simple color classification
    if (r > 200 && g < 100 && b < 100) return 'Red';
    if (g > 200 && r < 100 && b < 100) return 'Green';
    if (b > 200 && r < 100 && g < 100) return 'Blue';
    if (r > 200 && g > 200 && b < 100) return 'Yellow';
    if (r > 200 && b > 200 && g < 100) return 'Magenta';
    if (g > 200 && b > 200 && r < 100) return 'Cyan';
    if (r > 180 && g > 180 && b > 180) return 'White';
    if (r < 50 && g < 50 && b < 50) return 'Black';
    if (r > g && r > b) return 'Reddish';
    if (g > r && g > b) return 'Greenish';
    if (b > r && b > g) return 'Bluish';

    return 'Mixed';
  }

  static String getDominantColor(Map<String, int> colorCounts) {
    if (colorCounts.isEmpty) return 'Unknown';

    String dominantColor = '';
    int maxCount = 0;

    colorCounts.forEach((color, count) {
      if (count > maxCount) {
        maxCount = count;
        dominantColor = color;
      }
    });

    return dominantColor;
  }
}
