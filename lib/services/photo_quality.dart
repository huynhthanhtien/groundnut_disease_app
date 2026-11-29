import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A conservative quality screen. It estimates lighting and detail from pixels;
/// it cannot identify the plant or determine whether the framing is appropriate.
String? photoQualityIssue(Uint8List bytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {
    return 'Không đọc được ảnh. Hãy thử ảnh JPG hoặc PNG khác.';
  }
  if (decoded == null) {
    return 'Không đọc được ảnh. Hãy thử ảnh JPG hoặc PNG khác.';
  }
  if (math.min(decoded.width, decoded.height) < 96) {
    return 'Ảnh quá nhỏ để thấy rõ triệu chứng. Hãy chụp hoặc chọn ảnh lớn hơn.';
  }
  final sample = img.copyResize(
    decoded,
    width: decoded.width >= decoded.height ? 256 : null,
    height: decoded.width < decoded.height ? 256 : null,
    interpolation: img.Interpolation.average,
  );
  if (math.min(sample.width, sample.height) < 12) {
    return 'Ảnh quá hẹp. Hãy chụp lại để thấy trọn lá, gốc hoặc quả.';
  }

  final luminance = [
    for (final pixel in sample)
      (0.2126 * pixel.rNormalized +
              0.7152 * pixel.gNormalized +
              0.0722 * pixel.bNormalized) *
          255,
  ];
  final average = luminance.reduce((a, b) => a + b) / luminance.length;
  final darkPixels = luminance.where((value) => value < 32).length;
  final brightPixels = luminance.where((value) => value > 246).length;
  if (average < 37 || darkPixels / luminance.length > 0.90) {
    return 'Ảnh quá tối. Hãy chụp lại ở nơi sáng hơn và tránh ngược sáng.';
  }
  if (brightPixels / luminance.length > 0.92) {
    return 'Ảnh quá chói. Hãy giảm ánh sáng trực tiếp hoặc đổi góc chụp.';
  }

  var detail = 0.0;
  final width = sample.width;
  for (var y = 1; y < sample.height - 1; y++) {
    for (var x = 1; x < width - 1; x++) {
      final i = y * width + x;
      final edge =
          4 * luminance[i] -
          luminance[i - 1] -
          luminance[i + 1] -
          luminance[i - width] -
          luminance[i + width];
      detail += edge * edge;
    }
  }
  if (detail / ((width - 2) * (sample.height - 2)) < 9) {
    return 'Ảnh có thể bị mờ hoặc ít chi tiết. Hãy lấy nét vào vùng có triệu chứng và thử lại.';
  }
  return null;
}
