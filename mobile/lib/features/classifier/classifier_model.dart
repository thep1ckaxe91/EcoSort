/// Kết quả nhận diện on-device từ mô hình TFLite
class ClassifierResult {
  final String label;
  final double confidence;
  final int inferenceTimeMs;
  final bool requiresClarification;
  final int? classIndex;

  /// Các lớp điểm cao nhất (gồm cả lớp đứng đầu), xếp giảm dần.
  /// Dùng để gợi ý "Có phải là…?" khi model chưa chắc.
  final List<int> topClassIndices;

  const ClassifierResult({
    required this.label,
    required this.confidence,
    required this.inferenceTimeMs,
    this.requiresClarification = false,
    this.classIndex,
    this.topClassIndices = const [],
  });

  /// Ngưỡng tự tin tối thiểu (60%) theo PRD & review HCI.
  /// Dưới 60% app không tự kết luận mà cho người dùng chọn trong vài món gần nhất.
  bool get isConfident => confidence >= 0.60;
}

