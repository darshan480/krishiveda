import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Pure-Dart image preprocessor matching the exported PlantVillage TFLite
/// model contract (`224x224` RGB `float32` normalized to `[0.0, 1.0]`).
abstract final class DiseaseImagePreprocessor {
  static const int inputWidth = 224;
  static const int inputHeight = 224;
  static const int channels = 3;

  /// Preprocesses raw encoded image bytes inside a background [Isolate].
  static Future<Float32List> preprocessAsync(Uint8List imageBytes) {
    return Isolate.run(() => preprocessSync(imageBytes));
  }

  /// Synchronous preprocessing for tests and isolate execution.
  static Float32List preprocessSync(Uint8List imageBytes) {
    if (imageBytes.isEmpty) {
      throw const FormatException('Image bytes cannot be empty.');
    }
    final img.Image? decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException(
        'Unsupported or corrupted image file. Please select a clear JPG or PNG leaf photo.',
      );
    }

    final img.Image resized = img.copyResize(
      decoded,
      width: inputWidth,
      height: inputHeight,
      interpolation: img.Interpolation.linear,
    );

    final Float32List buffer =
        Float32List(inputWidth * inputHeight * channels);
    int idx = 0;
    for (int y = 0; y < inputHeight; y++) {
      for (int x = 0; x < inputWidth; x++) {
        final img.Pixel pixel = resized.getPixel(x, y);
        buffer[idx++] = pixel.r / 255.0;
        buffer[idx++] = pixel.g / 255.0;
        buffer[idx++] = pixel.b / 255.0;
      }
    }
    return buffer;
  }
}
