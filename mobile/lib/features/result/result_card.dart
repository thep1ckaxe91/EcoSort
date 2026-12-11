import 'package:flutter/material.dart';
import '../../core/accessibility/accessibility_utils.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/tts/tts_service.dart';
import '../knowledge_base/waste_rule_model.dart';

/// Thẻ hiển thị kết quả phân loại rác theo chuẩn Wireframe & WCAG 2.1 AA
class ResultCard extends StatefulWidget {
  final VoidCallback? onChangeAnswer;
  final String? chosenLabel;
  final String itemName;
  final WasteStream stream;
  final String instructions;
  final VoidCallback? onClose;
  final VoidCallback? onReportWrong;

  /// Tự động đọc kết quả bằng TTS khi thẻ xuất hiện (mặc định tắt).
  /// Khi bật, thẻ KHÔNG gửi thông báo TalkBack nữa để tránh hai giọng nói chồng nhau.
  final bool autoSpeak;

  /// Đánh dấu cảnh báo đỏ nếu vật phẩm (hoặc nhánh trạng thái) là chất thải nguy hại.
  final bool isHazardous;

  /// Trích dẫn pháp lý CV 9368/BTNMT-KSONMT phục vụ mục "Vì sao?".
  final String? legalCitation;

  /// Độ tin cậy suy luận TFLite (0.0..1.0) hiển thị tùy chọn trên thẻ.
  final double? confidence;

  /// Câu thoại TTS tự nhiên riêng từ `rules.json` (fallback về [_spokenText] nếu null).
  final String? ttsText;

  const ResultCard({
    super.key,
    required this.itemName,
    required this.stream,
    required this.instructions,
    this.onClose,
    this.onChangeAnswer,
    this.chosenLabel,
    this.onReportWrong,
    this.autoSpeak = false,
    this.isHazardous = false,
    this.legalCitation,
    this.confidence,
    this.ttsText,
  });

  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> {
  String get _spokenText =>
      widget.ttsText ??
      '${widget.itemName}: ${widget.stream.displayName}. ${widget.instructions}';

  @override
  void initState() {
    super.initState();
    _deliverResult();
  }

  @override
  void didUpdateWidget(covariant ResultCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Camera view thay thẻ mới tại cùng vị trí => widget được cập nhật chứ không tạo lại
    final changed = oldWidget.itemName != widget.itemName ||
        oldWidget.stream != widget.stream ||
        oldWidget.instructions != widget.instructions;
    if (changed) {
      _deliverResult();
    }
  }

  @override
  void dispose() {
    // Đóng thẻ (hoặc thẻ bị gỡ) thì dừng đọc
    TtsService().stop();
    super.dispose();
  }

  /// Báo kết quả đúng MỘT lần khi thẻ xuất hiện hoặc đổi nội dung:
  /// - autoSpeak bật: TTS đọc, không gửi thông báo TalkBack (tránh nói chồng).
  /// - autoSpeak tắt: gửi một thông báo cho TalkBack.
  void _deliverResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autoSpeak) {
        TtsService().speak(_spokenText);
      } else {
        AccessibilityUtils.announce(context, _spokenText);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final accent =
        widget.isHazardous ? AppColors.hazardous : widget.stream.color;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: accent, borderRadius: BorderRadius.circular(20)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
                widget.isHazardous
                    ? Icons.warning_amber_rounded
                    : widget.stream.icon,
                color: Colors.white),
            const SizedBox(height: 12),
            Text(widget.itemName, style: const TextStyle(color: Colors.white)),
            if (widget.isHazardous)
              const Text('Chất thải nguy hại',
                  style: TextStyle(color: Colors.white)),
            Text(
                widget.isHazardous
                    ? 'Để riêng, không bỏ lẫn'
                    : widget.stream.displayName,
                style: theme.headlineMedium?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ]),
        ),
        const SizedBox(height: 22),
        Text('Việc cần làm', style: theme.titleMedium),
        Text(widget.instructions,
            style: theme.bodyLarge?.copyWith(height: 1.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
              onPressed: () => TtsService().speak(_spokenText),
              icon: const Icon(Icons.volume_up),
              label: const Text('Nghe hướng dẫn')),
          if (widget.onChangeAnswer != null)
            OutlinedButton(
                onPressed: widget.onChangeAnswer,
                child: const Text('Đổi câu trả lời')),
        ]),
        if (widget.chosenLabel != null ||
            widget.legalCitation != null ||
            widget.confidence != null)
          ExpansionTile(
              title: const Text('Vì sao?'),
              tilePadding: EdgeInsets.zero,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.chosenLabel != null)
                  Text('Trạng thái đã chọn: ${widget.chosenLabel}'),
                if (widget.legalCitation != null) Text(widget.legalCitation!),
                if (widget.confidence != null)
                  Text('Tin cậy: ${(widget.confidence! * 100).round()}%'),
              ]),
        const SizedBox(height: 16),
        if (widget.onClose != null)
          FilledButton.icon(
              onPressed: widget.onClose,
              icon: const Icon(Icons.close),
              label: const Text('Quét món khác')),
        TextButton.icon(
            onPressed: widget.onReportWrong ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(AppStrings.feedbackThankYou)));
                },
            icon: const Icon(Icons.flag_outlined),
            label: const Text(AppStrings.reportWrongButton)),
      ],
    );
  }
}
