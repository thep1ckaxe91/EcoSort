import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'classifier_model.dart';
import 'waste_classifier.dart';

/// Triển khai suy luận on-device thực tế bằng `tflite_flutter` cho `ecosort_v2.tflite`.
/// Mô hình MobileNetV3Small đã tích hợp lớp tiền xử lý bên trong đồ thị, nên tensor đầu vào
/// nhận trực tiếp `[1, 224, 224, 3]` giá trị float32 RGB trong khoảng `[0.0, 255.0]`.
class TfliteWasteClassifier implements WasteClassifier {
  static const String defaultModelAssetPath = 'assets/models/ecosort_v2.tflite';
  static const String defaultLabelsAssetPath = 'assets/kb/labels.txt';
  static const int inputSize = 224;

  final String modelAssetPath;
  final String labelsAssetPath;
  final int numThreads;

  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isReady = false;

  TfliteWasteClassifier({
    this.modelAssetPath = defaultModelAssetPath,
    this.labelsAssetPath = defaultLabelsAssetPath,
    this.numThreads = 4,
  });

  @override
  bool get isReady => _isReady;

  List<String> get labels => List.unmodifiable(_labels);

  @override
  Future<void> initialize({AssetBundle? bundle}) async {
    if (_isReady) return;

    final source = bundle ?? rootBundle;
    try {
      final content = await source.loadString(labelsAssetPath);
      _labels = const LineSplitter()
          .convert(content)
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      _labels = MockWasteClassifier.defaultEcoSortLabels;
    }

    final options = InterpreterOptions()..threads = numThreads;
    try {
      _interpreter = await Interpreter.fromAsset(
        modelAssetPath,
        options: options,
      );
      _isReady = true;
    } finally {
      options.delete();
    }
  }

  /// Giải mã ảnh JPEG/PNG, chuẩn hoá hướng EXIF, crop vuông giữa khung hình (khớp viewfinder)
  /// rồi resize song tuyến tính về 224x224 và trả về mảng phẳng float32 `[0, 255]`.
  static Float32List preprocessImageBytesToFloat32(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException('Không thể giải mã dữ liệu ảnh đầu vào.');
    }

    final oriented = img.bakeOrientation(decoded);
    final cropSize =
        oriented.width < oriented.height ? oriented.width : oriented.height;
    final cropped = img.copyCrop(
      oriented,
      x: (oriented.width - cropSize) ~/ 2,
      y: (oriented.height - cropSize) ~/ 2,
      width: cropSize,
      height: cropSize,
    );

    final resized = img.copyResize(
      cropped,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    final buffer = Float32List(inputSize * inputSize * 3);
    var offset = 0;
    for (var y = 0; y < inputSize; y++) {
      for (var x = 0; x < inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        buffer[offset++] = pixel.rNormalized.toDouble() * 255.0;
        buffer[offset++] = pixel.gNormalized.toDouble() * 255.0;
        buffer[offset++] = pixel.bNormalized.toDouble() * 255.0;
      }
    }
    return buffer;
  }

  @override
  Future<ClassifierResult> classifyImage(dynamic imageInput) async {
    if (!_isReady || _interpreter == null) {
      await initialize();
    }
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('TFLite Interpreter is not initialized.');
    }

    final Uint8List bytes;
    if (imageInput is Uint8List) {
      bytes = imageInput;
    } else if (imageInput is String) {
      bytes = await File(imageInput).readAsBytes();
    } else {
      throw ArgumentError('Unsupported imageInput type: ${imageInput.runtimeType}');
    }

    final sw = Stopwatch()..start();
    final flatInput = preprocessImageBytesToFloat32(bytes);
    final inputTensor = flatInput.reshape([1, inputSize, inputSize, 3]);

    final numClasses = _labels.isNotEmpty ? _labels.length : 20;
    final outputBuffer =
        List<double>.filled(numClasses, 0.0).reshape([1, numClasses]);

    interpreter.run(inputTensor, outputBuffer);
    sw.stop();

    final probs = (outputBuffer[0] as List).cast<num>();
    var bestIdx = 0;
    var bestProb = -1.0;
    for (var i = 0; i < probs.length; i++) {
      final p = probs[i].toDouble();
      if (p > bestProb) {
        bestProb = p;
        bestIdx = i;
      }
    }

    final label =
        bestIdx < _labels.length ? _labels[bestIdx] : 'class_$bestIdx';

    final ranked = List<int>.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));

    return ClassifierResult(
      label: label,
      confidence: bestProb.clamp(0.0, 1.0),
      inferenceTimeMs: sw.elapsedMilliseconds,
      classIndex: bestIdx,
      topClassIndices: ranked.take(3).toList(growable: false),
    );
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isReady = false;
  }
}
