import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../features/knowledge_base/waste_rule_model.dart';
import '../../features/knowledge_base/waste_rule_repository.dart';

/// Giao diện trừu tượng bọc plugin ASR (`speech_to_text`) để dễ kiểm thử đơn vị.
abstract class AsrEngine {
  Future<bool> initialize({ValueChanged<String>? onStatus, ValueChanged<dynamic>? onError});
  Future<void> listen({
    required String localeId,
    required ValueChanged<String> onTranscript,
    Duration listenFor,
    ValueChanged<String>? onPartial,
    ValueChanged<List<String>>? onFinalAlternates,
  });
  Future<void> stop();
  bool get isListening;
}

/// Triển khai mặc định bọc `speech_to_text` cấu hình `vi_VN`.
/// Khởi tạo lười (lazy) để không đụng Platform Channel trong unit tests.
class SpeechToTextAsrEngine implements AsrEngine {
  SpeechToText? _plugin;

  SpeechToText _resolvePlugin() => _plugin ??= SpeechToText();

  @override
  bool get isListening => _plugin?.isListening ?? false;

  @override
  Future<bool> initialize({
    ValueChanged<String>? onStatus,
    ValueChanged<dynamic>? onError,
  }) async {
    final plugin = _resolvePlugin();
    return plugin.initialize(
      onStatus: onStatus,
      onError: (err) => onError?.call(err),
    );
  }

  @override
  Future<void> listen({
    required String localeId,
    required ValueChanged<String> onTranscript,
    Duration listenFor = const Duration(seconds: 6),
    ValueChanged<String>? onPartial,
    ValueChanged<List<String>>? onFinalAlternates,
  }) async {
    final plugin = _resolvePlugin();
    await plugin.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: listenFor,
        partialResults: true,
      ),
      onResult: (result) {
        // Chỉ xử lý câu đã nói xong. Kết quả tạm (vd "pi") có thể khớp nhầm
        // "Hộp pizza" rồi mở thêm màn thứ hai khi nghe đủ "pin tiểu".
        if (result.recognizedWords.isEmpty) return;
        if (result.finalResult) {
          // Từ ngắn như "pin" hay bị nghe nhầm; các phương án dự phòng của
          // bộ nhận giọng thường chứa chữ đúng.
          final alts = result.alternates
              .map((w) => w.recognizedWords)
              .where((w) => w.isNotEmpty)
              .toList(growable: false);
          if (alts.isNotEmpty) onFinalAlternates?.call(alts);
          onTranscript(result.recognizedWords);
        } else {
          onPartial?.call(result.recognizedWords);
        }
      },
    );
  }

  @override
  Future<void> stop() async {
    if (_plugin != null) {
      await _plugin!.stop();
    }
  }
}

/// Kết quả phân tích câu nói tiếng Việt thành vật phẩm và trạng thái vật lý (US-03 AC-03.5).
class VoiceQueryMatch {
  final String rawTranscript;
  final String normalizedItemQuery;
  final WasteRuleItem? matchedRule;
  final bool? inferredIsClean;
  final bool? inferredHasFood;

  /// Các món có thể đúng khi câu nói chưa đủ rõ (vd chỉ nói "hộp").
  /// Rỗng khi đã chắc chắn ([matchedRule] khác null) hoặc không khớp món nào.
  final List<WasteRuleItem> candidates;

  const VoiceQueryMatch({
    required this.rawTranscript,
    required this.normalizedItemQuery,
    required this.matchedRule,
    required this.inferredIsClean,
    required this.inferredHasFood,
    this.candidates = const [],
  });

  /// True nếu câu nói đã chứa đủ trạng thái để bỏ qua hộp thoại hỏi lại (Clarification Dialog).
  bool get hasInferredState => inferredIsClean != null;
}

/// Bộ phân tích câu nói tiếng Việt thành truy vấn `WasteRuleRepository` + tách trạng thái sạch/bẩn.
class VoiceQueryResolver {
  static const List<String> _dirtyOrFoodPhrases = [
    'con thuc an',
    'dinh dau mo',
    'dinh dau',
    'dinh ban',
    'chua rua',
    'con sua',
    'con nuoc',
    'con tran chau',
    'con da',
    'bi ban',
    'uot ban',
    'nhiem khuan',
    'nguoi benh',
  ];

  static const List<String> _cleanPhrases = [
    'da rua sach',
    'da trang sach',
    'con sach',
    'da sach',
    'kho rao',
    'sach se',
    'da do het',
    'khong dinh',
  ];

  static const List<String> _fillerPhrases = [
    'day la',
    'cho hoi',
    'vut vao dau',
    'bo thung nao',
    'bo vao dau',
    'phan loai',
    'cai nay la',
    'mon nay la',
    'thuoc nhom nao',
    'giup toi',
  ];

  /// Cách bộ nhận giọng hay nghe nhầm khi người dùng nói từng chữ ngắn.
  /// Chỉ áp dụng khi cả câu chỉ có đúng chữ đó, để không đổi nghĩa câu dài.
  static const Map<String, String> _shortMishears = {
    'bin': 'pin',
    'pín': 'pin',
    'pỉn': 'pin',
    'pinh': 'pin',
    'phin': 'pin',
    'pim': 'pin',
    'pinn': 'pin',
    'ping': 'pin',
    'in': 'pin',
  };

  final WasteRuleRepository _repository;

  const VoiceQueryResolver(this._repository);

  /// Thử lần lượt các phương án nghe được; lấy phương án đầu tiên ra món chắc chắn,
  /// nếu không thì phương án đầu có gợi ý, cuối cùng là phương án chính.
  VoiceQueryMatch resolveAny(List<String> transcripts) {
    final options = transcripts.where((t) => t.trim().isNotEmpty).toList();
    if (options.isEmpty) return resolve('');
    final results = options.map(resolve).toList(growable: false);
    for (final r in results) {
      if (r.matchedRule != null) return r;
    }
    for (final r in results) {
      if (r.candidates.isNotEmpty) return r;
    }
    return results.first;
  }

  VoiceQueryMatch resolve(String transcript) {
    var raw = transcript.trim();
    final single = raw.toLowerCase().replaceAll(RegExp(r'[,.;:!?]+'), '').trim();
    raw = _shortMishears[single] ?? raw;
    if (raw.isEmpty) {
      return const VoiceQueryMatch(
        rawTranscript: '',
        normalizedItemQuery: '',
        matchedRule: null,
        inferredIsClean: null,
        inferredHasFood: null,
      );
    }

    var stripped = WasteRuleRepository.stripVietnameseDiacritics(raw)
        .replaceAll(RegExp(r'[,.;:!?]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    bool? isClean;
    bool? hasFood;

    for (final phrase in _dirtyOrFoodPhrases) {
      if (stripped.contains(phrase)) {
        isClean = false;
        hasFood = true;
        stripped = stripped.replaceAll(phrase, ' ');
      }
    }
    if (isClean == null) {
      for (final phrase in _cleanPhrases) {
        if (stripped.contains(phrase)) {
          isClean = true;
          hasFood = false;
          stripped = stripped.replaceAll(phrase, ' ');
        }
      }
    }

    for (final filler in _fillerPhrases) {
      stripped = stripped.replaceAll(filler, ' ');
    }
    final cleanedQuery = stripped.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Giữ dấu khi câu nói có dấu: bỏ dấu thì "củ" (khoai) trùng "cũ" (giấy báo cũ).
    final keepMarks = WasteRuleRepository.hasVietnameseDiacritics(raw);
    final kept = _words(cleanedQuery).toSet();
    final spokenWords = keepMarks
        ? _words(raw).where((w) =>
            kept.contains(WasteRuleRepository.stripVietnameseDiacritics(w)))
        : _words(cleanedQuery);
    final ranked = _rank(spokenWords.toSet(), keepMarks);
    WasteRuleItem? matched;
    var candidates = <WasteRuleItem>[];
    if (ranked.isNotEmpty) {
      final best = ranked.first;
      final runnerUp = ranked.length > 1 ? ranked[1] : null;
      final clearWinner = runnerUp == null || best.compareTo(runnerUp) < 0;
      // Chắc chắn khi: khớp trọn tên món, hoặc khớp >= 2 từ và hơn hẳn món khác.
      if (clearWinner && (best.fullName || best.words >= 2 || runnerUp == null)) {
        matched = best.rule;
      } else {
        candidates = ranked
            .where((m) => m.compareTo(best) == 0 || m.words == best.words)
            .take(4)
            .map((m) => m.rule)
            .toList(growable: false);
      }
    }

    return VoiceQueryMatch(
      rawTranscript: raw,
      normalizedItemQuery: cleanedQuery,
      matchedRule: matched,
      inferredIsClean: isClean,
      inferredHasFood: hasFood,
      candidates: candidates,
    );
  }

  /// Chấm điểm theo nguyên từ (không theo mẩu chữ), để "pi" không khớp "pizza".
  /// Với mỗi món lấy tên khớp tốt nhất: số từ của tên có trong câu nói,
  /// ưu tiên tên được nói trọn vẹn.
  static Iterable<String> _words(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[,.;:!?()/&-]+'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);

  List<_VoiceScore> _rank(Set<String> spoken, bool keepMarks) {
    if (spoken.isEmpty) return const [];
    final scores = <_VoiceScore>[];
    for (final rule in _repository.rules) {
      _VoiceScore? best;
      for (final name in rule.commonNamesVi) {
        final words = _words(keepMarks
                ? name
                : WasteRuleRepository.stripVietnameseDiacritics(name))
            .toSet(); // "Hộp cá hộp…" không được tính "hộp" hai lần
        if (words.isEmpty) continue;
        final hit = words.where(spoken.contains).length;
        if (hit == 0) continue;
        final score = _VoiceScore(rule, hit, hit == words.length, hit / words.length);
        if (best == null || score.compareTo(best) < 0) best = score;
      }
      if (best != null) scores.add(best);
    }
    scores.sort((a, b) => a.compareTo(b));
    return scores;
  }
}

class _VoiceScore implements Comparable<_VoiceScore> {
  final WasteRuleItem rule;
  final int words;
  final bool fullName;
  final double coverage;

  const _VoiceScore(this.rule, this.words, this.fullName, this.coverage);

  /// Âm: tốt hơn. 0: ngang nhau.
  @override
  int compareTo(_VoiceScore other) {
    if (words != other.words) return other.words - words;
    if (fullName != other.fullName) return fullName ? -1 : 1;
    return other.coverage.compareTo(coverage);
  }
}

/// Dịch vụ nhận dạng giọng nói tiếng Việt (`vi_VN`) cho chế độ rảnh tay / người cao tuổi.
class AsrService {
  static final AsrService _instance = AsrService._internal();
  factory AsrService() => _instance;

  AsrService._internal();

  AsrEngine? _engine;
  bool _available = false;

  bool get isAvailable => _available;
  bool get isListening => _engine?.isListening ?? false;

  AsrEngine _getOrCreateEngine() => _engine ??= SpeechToTextAsrEngine();

  @visibleForTesting
  void setEngineForTesting(AsrEngine engine) {
    _engine = engine;
    _available = false;
  }

  Future<bool> ensureInitialized({
    ValueChanged<String>? onStatus,
    ValueChanged<dynamic>? onError,
  }) async {
    if (_available) return true;
    try {
      _available = await _getOrCreateEngine().initialize(
        onStatus: onStatus,
        onError: onError,
      );
      return _available;
    } on MissingPluginException {
      debugPrint('[ASR vi_VN]: MissingPluginException (headless mode).');
      _available = false;
      return false;
    } catch (e) {
      debugPrint('[ASR vi_VN]: Failed to initialize ASR: $e');
      _available = false;
      return false;
    }
  }

  Future<bool> startListening({
    required ValueChanged<String> onTranscript,
    Duration listenFor = const Duration(seconds: 6),
    ValueChanged<String>? onPartial,
    ValueChanged<List<String>>? onFinalAlternates,
  }) async {
    final ready = await ensureInitialized();
    if (!ready) return false;
    try {
      await _getOrCreateEngine().listen(
        localeId: 'vi_VN',
        onTranscript: onTranscript,
        listenFor: listenFor,
        onPartial: onPartial,
        onFinalAlternates: onFinalAlternates,
      );
      return true;
    } on MissingPluginException {
      return false;
    } catch (e) {
      debugPrint('[ASR vi_VN]: Error starting listen: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    if (_engine == null) return;
    try {
      await _engine!.stop();
    } on MissingPluginException {
      debugPrint('[ASR Stopped]');
    } catch (e) {
      debugPrint('[ASR Stop Error]: $e');
    }
  }
}
