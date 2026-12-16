import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/asr/asr_service.dart';
import '../../core/benchmark/inference_benchmark_logger.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/settings/user_settings_repository.dart';
import '../../core/storage/key_value_store.dart';
import '../classifier/tflite_waste_classifier.dart';
import '../classifier/waste_classifier.dart';
import '../feedback/feedback_repository.dart';
import '../history/eco_streak_repository.dart';
import '../knowledge_base/offline_search_sheet.dart';
import '../knowledge_base/waste_rule_model.dart';
import '../knowledge_base/waste_rule_repository.dart';
import '../result/clarification_dialog.dart';
import '../result/result_card.dart';

/// Màn hình Camera Preview & Quét nhận diện rác thời gian thực theo chuẩn Wireframe
/// Việc cần làm với camera khi vòng đời app thay đổi.
enum CameraLifecycleAction { none, release, resume }

/// Quyết định tắt / mở lại camera theo vòng đời app.
///
/// - Rời màn hình (kéo thanh thông báo, chuyển app) khi camera đang chạy:
///   tắt camera để trả cho hệ thống.
/// - Quay lại app: chỉ mở lại khi chính app đã tắt camera ở bước trên.
///   Không mở lại sau khi người dùng từ chối quyền, để tránh hỏi quyền lặp
///   (hộp thoại xin quyền cũng làm app chuyển inactive rồi resumed).
CameraLifecycleAction cameraLifecycleAction(
  AppLifecycleState state, {
  required bool hasActiveCamera,
  required bool pausedByLifecycle,
}) {
  switch (state) {
    case AppLifecycleState.inactive:
    case AppLifecycleState.hidden:
    case AppLifecycleState.paused:
      return hasActiveCamera
          ? CameraLifecycleAction.release
          : CameraLifecycleAction.none;
    case AppLifecycleState.resumed:
      return pausedByLifecycle
          ? CameraLifecycleAction.resume
          : CameraLifecycleAction.none;
    case AppLifecycleState.detached:
      return CameraLifecycleAction.none;
  }
}

class CameraView extends StatefulWidget {
  final WasteClassifier? classifier;
  final WasteRuleRepository? ruleRepository;
  final EcoStreakRepository? streakRepository;
  final FeedbackRepository? feedbackRepository;
  final UserSettingsRepository? settingsRepository;
  final AsrService? asrService;
  final InferenceBenchmarkLogger? benchmarkLogger;

  const CameraView({
    super.key,
    this.classifier,
    this.ruleRepository,
    this.streakRepository,
    this.feedbackRepository,
    this.settingsRepository,
    this.asrService,
    this.benchmarkLogger,
  });

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isCameraInitialized = false;

  /// App đã tự tắt camera khi rời màn hình; bật thì mở lại khi quay về.
  bool _cameraPausedByLifecycle = false;
  bool _busy = false;
  bool _lowConfidence = false;
  List<WasteRuleItem> _guesses = const [];
  bool _isFlashOn = false;
  bool _isListeningVoice = false;
  String _voicePartial = '';
  Timer? _voiceTimeout;
  String? _statusMessage;
  ResultCard? _currentResult;

  late WasteClassifier _classifier;
  WasteRuleRepository? _ruleRepository;
  EcoStreakRepository? _streakRepository;
  FeedbackRepository? _feedbackRepository;
  UserSettingsRepository? _settingsRepository;
  late final AsrService _asrService;
  late final InferenceBenchmarkLogger _benchmarkLogger;

  UserSettings _settings = const UserSettings();
  EcoStreakSummary? _streakSummary;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _classifier = widget.classifier ?? TfliteWasteClassifier();
    _ruleRepository = widget.ruleRepository;
    _streakRepository = widget.streakRepository;
    _feedbackRepository = widget.feedbackRepository;
    _settingsRepository = widget.settingsRepository;
    _asrService = widget.asrService ?? AsrService();
    _benchmarkLogger = widget.benchmarkLogger ?? InferenceBenchmarkLogger();
    _initializeServices();
    _initializeCamera();
  }

  Future<void> _initializeServices() async {
    try {
      await _classifier.initialize();
    } catch (e) {
      // Fallback an toàn sang Mock khi chạy headless test (chưa có libtensorflowlite_c)
      debugPrint(
          '[CameraView] TFLite unavailable ($e), falling back to MockWasteClassifier.');
      if (widget.classifier == null) {
        _classifier = MockWasteClassifier(defaultLabel: 'hop_sua_giay');
        await _classifier.initialize();
      }
    }

    if (_ruleRepository == null) {
      try {
        _ruleRepository = await WasteRuleRepository.loadFromAsset();
      } catch (e) {
        debugPrint('[CameraView] Error loading rules.json asset: $e');
      }
    }

    if (_streakRepository == null) {
      try {
        _streakRepository = await EcoStreakRepository.create();
      } catch (e) {
        debugPrint('[CameraView] Error initializing EcoStreakRepository: $e');
      }
    }

    if (_feedbackRepository == null) {
      try {
        _feedbackRepository = await FeedbackRepository.create();
      } catch (e) {
        debugPrint('[CameraView] Error initializing FeedbackRepository: $e');
      }
    }

    if (_settingsRepository == null) {
      try {
        _settingsRepository = await UserSettingsRepository.create();
      } catch (e) {
        debugPrint(
            '[CameraView] Error initializing UserSettingsRepository: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      if (_settingsRepository != null) {
        _settingsRepository!.syncToTtsService();
        _settings = _settingsRepository!.load();
      }
      if (_streakRepository != null) {
        _streakSummary = _streakRepository!.getSummary();
      }
    });
  }

  @override
  void dispose() {
    _voiceTimeout?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _classifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cameraController = _controller;
    // Trước đây hàm thoát sớm khi _controller == null, nên sau khi tắt camera
    // ở inactive thì resumed không bao giờ mở lại: camera đen sau khi kéo
    // thanh thông báo hoặc chuyển app.
    final action = cameraLifecycleAction(
      state,
      hasActiveCamera:
          cameraController != null && cameraController.value.isInitialized,
      pausedByLifecycle: _cameraPausedByLifecycle,
    );

    switch (action) {
      case CameraLifecycleAction.release:
        _cameraPausedByLifecycle = true;
        _isFlashOn = false;
        cameraController!.dispose();
        if (mounted) {
          setState(() {
            _controller = null;
            _isCameraInitialized = false;
          });
        }
      case CameraLifecycleAction.resume:
        _cameraPausedByLifecycle = false;
        _initializeCamera();
      case CameraLifecycleAction.none:
        break;
    }
  }

  Future<void> _initializeCamera() async {
    // Hủy controller cũ nếu có trước khi tạo mới
    await _controller?.dispose();

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _controller = null;
          _isCameraInitialized = false;
          _statusMessage = AppStrings.cameraNotFound;
        });
        return;
      }

      // Ưu tiên camera sau (Back Camera)
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _controller = controller;
      await controller.initialize();

      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _statusMessage = null;
      });
    } on CameraException catch (e) {
      debugPrint('[CameraView] CameraException: ${e.code} - ${e.description}');
      if (!mounted) return;
      setState(() {
        _controller = null;
        _isCameraInitialized = false;
        if (e.code == 'CameraAccessDenied' ||
            e.code == 'CameraAccessDeniedWithoutPrompt') {
          _statusMessage = AppStrings.cameraPermissionDenied;
        } else {
          _statusMessage = AppStrings.cameraErrorGeneric;
        }
      });
    } catch (e) {
      debugPrint('[CameraView] Unexpected camera error: $e');
      if (!mounted) return;
      setState(() {
        _controller = null;
        _isCameraInitialized = false;
        _statusMessage = AppStrings.cameraErrorGeneric;
      });
    }
  }

  void _showNotice(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      ),
    );
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_isCameraInitialized) {
      return;
    }

    try {
      final newFlashState = !_isFlashOn;
      await _controller!.setFlashMode(
        newFlashState ? FlashMode.torch : FlashMode.off,
      );
      if (!mounted) return;
      setState(() {
        _isFlashOn = newFlashState;
      });
    } catch (e) {
      debugPrint('[CameraView] Toggle flash error: $e');
      // Giữ nguyên trạng thái hiển thị của đèn flash khi gặp lỗi
      _showNotice(AppStrings.flashError, duration: const Duration(seconds: 1));
    }
  }

  Future<void> _toggleElderlyMode() async {
    final repo =
        _settingsRepository ?? UserSettingsRepository(InMemoryKeyValueStore());
    _settingsRepository ??= repo;
    final updated = await repo.setElderlyMode(!_settings.elderlyModeEnabled);
    if (!mounted) return;
    setState(() => _settings = updated);
    _showNotice(
      updated.elderlyModeEnabled
          ? 'Đã bật Chế độ Người cao tuổi (chữ to & tự động đọc).'
          : 'Đã tắt Chế độ Người cao tuổi.',
    );
  }

  TextScaler _effectiveTextScaler(BuildContext context) {
    final current = MediaQuery.textScalerOf(context);
    return current.scale(1.0) >= _settings.textScaleFactor
        ? current
        : TextScaler.linear(_settings.textScaleFactor);
  }

  Widget _scaledOverlay(BuildContext context, Widget child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: _effectiveTextScaler(context)),
        child: child,
      );

  void _openOfflineSearch({
    String? initialQuery,
    List<WasteRuleItem>? suggestions,
    String? title,
  }) {
    final ruleRepo = _ruleRepository;
    if (ruleRepo == null) {
      _showNotice('Đang nạp cơ sở dữ liệu phân loại, vui lòng thử lại.');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _scaledOverlay(
          ctx,
          OfflineSearchSheet(
            repository: ruleRepo,
            initialQuery: initialQuery,
            suggestions: suggestions,
            title: title,
            onRuleSelected: (rule) => _handleResolvedRule(
              ruleRepo: ruleRepo,
              rule: rule,
              confidence: 1.0,
              fromCatalog: true,
            ),
          )),
    );
  }

  Future<void> _onVoiceSearch() async {
    final ruleRepo = _ruleRepository;
    if (ruleRepo == null) {
      _showNotice(AppStrings.voiceFeatureNotice);
      return;
    }

    if (_isListeningVoice) {
      _voiceTimeout?.cancel();
      await _asrService.stopListening();
      if (mounted) {
        setState(() {
          _isListeningVoice = false;
          _voicePartial = '';
        });
      }
      return;
    }

    setState(() {
      _isListeningVoice = true;
      _voicePartial = '';
    });
    void handleFinal(List<String> transcripts) {
      // Chặn gọi lặp: một lượt nghe chỉ mở một kết quả.
      if (!mounted || !_isListeningVoice) return;
      _voiceTimeout?.cancel();
      setState(() {
        _isListeningVoice = false;
        _voicePartial = '';
      });
      final transcript = transcripts.first;
      final match = VoiceQueryResolver(ruleRepo).resolveAny(transcripts);
      if (match.matchedRule == null) {
        // Không tự đoán: cho người dùng thấy app nghe được gì và tự chọn.
        _openOfflineSearch(
          initialQuery: match.candidates.isEmpty ? transcript : null,
          suggestions: match.candidates.isEmpty ? null : match.candidates,
          title: match.candidates.isEmpty
              ? 'App nghe được “$transcript”. Sửa lại tên món nhé'
              : 'App nghe được “$transcript”. Ý bạn là món nào?',
        );
        return;
      }
      _handleResolvedRule(
        ruleRepo: ruleRepo,
        rule: match.matchedRule!,
        confidence: 1.0,
        inferredIsClean: match.inferredIsClean,
        inferredHasFood: match.inferredHasFood,
      );
    }

    final started = await _asrService.startListening(
      onPartial: (text) {
        if (mounted && _isListeningVoice) setState(() => _voicePartial = text);
      },
      onFinalAlternates: handleFinal,
      onTranscript: (t) => handleFinal([t]),
    );

    if (!mounted) return;
    if (started) {
      if (_isListeningVoice) {
        // Từ ngắn ("pin") đôi khi không có kết quả cuối trên Android: hết giờ nghe
        // (6 giây) mà vẫn chưa xử lý thì dùng chữ đang nghe được, hoặc báo chưa nghe rõ.
        _voiceTimeout?.cancel();
        _voiceTimeout = Timer(const Duration(seconds: 7), () {
          if (!mounted || !_isListeningVoice) return;
          final heard = _voicePartial;
          if (heard.isNotEmpty) {
            handleFinal([heard]);
          } else {
            setState(() => _isListeningVoice = false);
            _asrService.stopListening();
            _showNotice('Chưa nghe rõ. Bấm Nói và nói lại, hoặc chọn Danh mục.');
          }
        });
      }
    } else {
      setState(() => _isListeningVoice = false);
      _showNotice('Micro chưa sẵn sàng. Bạn có thể chọn Danh mục.');
    }
  }

  void _showBenchmarkDialog() {
    final summary = _benchmarkLogger.summarize();
    final totalReports = _feedbackRepository?.loadAllReports().length ?? 0;
    final pendingReports = _feedbackRepository?.getPendingReports().length ?? 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hiệu năng & Nhật ký Offline (v3)'),
        content: Text(
          'Chuỗi ${_streakSummary?.dailyStreak ?? 0} ngày · ${_streakSummary?.ecoPoints ?? 0} điểm\n'
          'Số mẫu đã đo: ${summary.sampleCount}\n'
          'Inference p50 / p95: ${summary.p50InferenceMs.toStringAsFixed(1)} ms / ${summary.p95InferenceMs.toStringAsFixed(1)} ms\n'
          'Tổng thời gian p95: ${summary.p95TaskTimeMs.toStringAsFixed(0)} ms\n'
          'Mẫu < 60% tin cậy: ${summary.lowConfidenceCount}\n'
          'Đạt mục tiêu <= ${BenchmarkSummary.maxInferenceTargetMs.toInt()}ms: ${summary.meetsInferenceLatencyTarget ? "ĐẠT" : "CHƯA CÓ MẪU / VƯỢT"}\n'
          'Phản hồi sai offline: $pendingReports chờ đồng bộ ($totalReports tổng)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Future<void> _onCapture() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _capture();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _capture() async {
    final taskStopwatch = Stopwatch()..start();

    // 1. Chụp ảnh nếu camera thật đã khởi tạo
    dynamic imageInput;
    if (_controller != null && _isCameraInitialized) {
      try {
        final file = await _controller!.takePicture();
        imageInput = file.path;
      } catch (e) {
        debugPrint('[CameraView] takePicture error: $e');
      }
    }

    if (!mounted) return;

    // 2. Chạy suy luận on-device qua WasteClassifier
    final result =
        await _classifier.classifyImage(imageInput ?? 'mock_capture.jpg');
    taskStopwatch.stop();

    _benchmarkLogger.record(
      classIndex: result.classIndex ?? -1,
      confidence: result.confidence,
      inferenceMs: result.inferenceTimeMs,
      totalTaskMs: taskStopwatch.elapsedMilliseconds,
    );

    if (!mounted) return;

    // 3. Kiểm tra độ tự tin nhận diện (ngưỡng 0.60 per PRD & review HCI)
    if (!result.isConfident) {
      // Không chắc không có nghĩa là ảnh mờ: món có thể nằm ngoài 20 lớp
      // hoặc model phân vân giữa vài món. Cho người dùng chọn thay vì đoán.
      final repo = _ruleRepository;
      final indices = result.topClassIndices.isNotEmpty
          ? result.topClassIndices
          : [if (result.classIndex != null) result.classIndex!];
      setState(() {
        _guesses = repo == null
            ? const []
            : indices
                .map(repo.lookupByIndex)
                .whereType<WasteRuleItem>()
                .toList(growable: false);
        _lowConfidence = true;
      });
      return;
    }

    // 4. Tra cứu quy tắc từ rules.json qua WasteRuleRepository
    final ruleRepo = _ruleRepository;
    WasteRuleItem? rule;
    if (ruleRepo != null) {
      if (result.classIndex != null) {
        rule = ruleRepo.lookupByIndex(result.classIndex!);
      }
      rule ??= ruleRepo.lookupById(result.label);
    }

    if (!mounted) return;

    // 5. Nếu chưa có repository (fallback an toàn khi chạy headless test)
    if (rule == null || ruleRepo == null) {
      _showFallbackDialog();
      return;
    }

    // 6. Phân nhánh theo trạng thái vật phẩm
    _handleResolvedRule(
      ruleRepo: ruleRepo,
      rule: rule,
      confidence: result.confidence,
    );
  }

  void _handleResolvedRule({
    required WasteRuleRepository ruleRepo,
    required WasteRuleItem rule,
    required double confidence,
    bool? inferredIsClean,
    bool? inferredHasFood,
    String? correctingId,
    bool fromCatalog = false,
  }) {
    final itemName = rule.itemId == 'manh_gom_su_thuy_tinh_vo'
        ? 'Mảnh thủy tinh hoặc gốm sứ vỡ'
        : rule.commonNamesVi.isNotEmpty
            ? rule.commonNamesVi.first
            : AppStrings.sampleItemTetraPak;

    if (rule.requiresClarification && inferredIsClean == null) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => _scaledOverlay(
            ctx,
            ClarificationDialog(
              itemName: itemName,
              rule: rule,
              // Tra từ Danh mục thì không có dự đoán nào để báo sai.
              onReportWrong: fromCatalog
                  ? null
                  : () => _handleReportWrong(
                        classIndex: rule.classIndex,
                        itemId: rule.itemId,
                        confidence: confidence,
                      ),
              onBranchSelected: (branch) {
                final decision = ruleRepo.resolveState(rule,
                    isClean: branch.isClean, hasFood: branch.hasFood);
                _displayDecision(
                  itemName: itemName,
                  decision: decision,
                  correctingId: correctingId,
                  confidence: confidence,
                  fromCatalog: fromCatalog,
                );
              },
            )),
      );
    } else {
      final decision = ruleRepo.resolveState(
        rule,
        isClean: inferredIsClean ?? true,
        hasFood: inferredHasFood ?? false,
      );
      _displayDecision(
        itemName: itemName,
        decision: decision,
        confidence: confidence,
        fromCatalog: fromCatalog,
      );
    }
  }

  Future<void> _displayDecision({
    required String itemName,
    required ResolvedWasteDecision decision,
    required double confidence,
    String? correctingId,
    bool fromCatalog = false,
  }) async {
    if (!mounted) return;
    final repo = _streakRepository;
    final time = DateTime.now();
    final historyId = correctingId ??
        '${time.microsecondsSinceEpoch}_${decision.item.itemId}';
    if (fromCatalog) {
      // Tra cứu trong Danh mục chưa phải một lượt phân loại:
      // không cộng điểm, không ghi lịch sử.
    } else if (correctingId != null) {
      await repo?.correctStream(historyId, decision.stream);
    } else {
      _streakSummary = await repo?.recordConfirmedSort(
          itemName: itemName,
          stream: decision.stream,
          classIndex: decision.item.classIndex,
          itemId: decision.item.itemId,
          confidence: confidence,
          now: time);
    }
    if (!mounted) return;
    setState(() {
      _lowConfidence = false;
      _currentResult = ResultCard(
        itemName: itemName,
        stream: decision.stream,
        instructions: decision.instructionsVi,
        autoSpeak: _settings.autoSpeakEnabled,
        isHazardous: decision.isHazardous,
        legalCitation: decision.legalCitation,
        confidence: confidence < 1.0 ? confidence : null,
        ttsText: decision.ttsReadoutVi,
        keepTip: decision.keepTipVi,
        keepDetail: decision.keepDetailVi,
        chosenLabel: decision.item.requiresClarification
            ? decision.branch.uiOptionLabelVi
            : null,
        onChangeAnswer:
            decision.item.requiresClarification && _ruleRepository != null
                ? () => _handleResolvedRule(
                    ruleRepo: _ruleRepository!,
                    rule: decision.item,
                    confidence: confidence,
                    correctingId: fromCatalog ? null : historyId,
                    fromCatalog: fromCatalog)
                : null,
        onClose: () {
          if (mounted) setState(() => _currentResult = null);
        },
        fromCatalog: fromCatalog,
        onReportWrong: fromCatalog
            ? null
            : () => _handleReportWrong(
                  classIndex: decision.item.classIndex,
                  itemId: decision.item.itemId,
                  confidence: confidence,
                ),
      );
    });
  }

  void _showFallbackDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => ClarificationDialog(
        itemName: AppStrings.sampleItemTetraPak,
        onStateSelected: (state) {
          if (!mounted) return;
          setState(() {
            if (state == PhysicalState.clean) {
              _currentResult = ResultCard(
                itemName: AppStrings.sampleItemTetraPakClean,
                stream: WasteStream.recyclable,
                instructions: AppStrings.sampleInstructionsClean,
                autoSpeak: _settings.autoSpeakEnabled,
                onClose: () => setState(() => _currentResult = null),
                onReportWrong: () => _handleReportWrong(
                  classIndex: 2,
                  itemId: 'hop_sua_giay',
                  confidence: 0.90,
                ),
              );
            } else {
              _currentResult = ResultCard(
                itemName: AppStrings.sampleItemTetraPakDirty,
                stream: WasteStream.residualWaste,
                instructions: AppStrings.sampleInstructionsDirty,
                autoSpeak: _settings.autoSpeakEnabled,
                onClose: () => setState(() => _currentResult = null),
                onReportWrong: () => _handleReportWrong(
                  classIndex: 2,
                  itemId: 'hop_sua_giay',
                  confidence: 0.90,
                ),
              );
            }
          });
        },
      ),
    );
  }

  Future<void> _handleReportWrong({
    required int classIndex,
    required String itemId,
    required double confidence,
  }) async {
    // Chỉ lưu nhãn trên máy, không gửi đi nên không cần hỏi đồng ý.
    // Khi làm đồng bộ (backlog B1) phải thêm bước xin đồng ý trước khi gửi.
    final feedbackRepo = _feedbackRepository;
    if (feedbackRepo != null) {
      if (!feedbackRepo.hasPrivacyOptIn) {
        await feedbackRepo.setPrivacyOptIn(true);
      }
      try {
        await feedbackRepo.submitReport(
          predictedClassIndex: classIndex,
          predictedItemId: itemId,
          correctedClassIndex: classIndex,
          correctedItemId: 'user_reported_incorrect',
          confidence: confidence,
          note: 'Người dùng bấm nút Kết quả này sai trên ResultCard',
        );
      } catch (e) {
        debugPrint('[CameraView] Error submitting feedback: $e');
      }
    }

    if (!mounted) return;
    _returnToCamera();
    _showNotice(AppStrings.feedbackThankYou);
    _openOfflineSearch();
  }

  void _returnToCamera() => setState(() {
        _currentResult = null;
        _lowConfidence = false;
      });

  @override
  Widget build(BuildContext context) {
    final scanning = _currentResult == null && !_lowConfidence;
    final foreground = scanning ? Colors.white : AppColors.textPrimary;
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: _effectiveTextScaler(context)),
      child: PopScope(
        canPop: scanning,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _returnToCamera();
        },
        child: Scaffold(
          backgroundColor:
              scanning ? AppColors.cameraSurface : AppColors.background,
          appBar: AppBar(
            centerTitle: false,
            backgroundColor:
                scanning ? AppColors.cameraSurface : AppColors.background,
            foregroundColor: foreground,
            title: GestureDetector(
                onLongPress: _showBenchmarkDialog,
                child: Text(AppStrings.appName,
                    style: TextStyle(
                        color: foreground, fontWeight: FontWeight.w800))),
            actions: [
              if (scanning && _isCameraInitialized)
                IconButton(
                    onPressed: _toggleFlash,
                    tooltip: AppStrings.cameraFlash,
                    icon: Icon(_isFlashOn ? Icons.flash_on : Icons.flash_off)),
              TextButton.icon(
                  onPressed: _toggleElderlyMode,
                  style: TextButton.styleFrom(foregroundColor: foreground),
                  icon: Icon(_settings.elderlyModeEnabled
                      ? Icons.check
                      : Icons.text_fields),
                  label: const Text('Chữ lớn')),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
              child: _currentResult ??
                  (_lowConfidence ? _retryView() : _scanner())),
        ),
      ),
    );
  }

  void _pickGuess(WasteRuleItem rule) {
    final repo = _ruleRepository;
    if (repo == null) return;
    _returnToCamera();
    _handleResolvedRule(ruleRepo: repo, rule: rule, confidence: 1.0);
  }

  String _guessName(WasteRuleItem rule) =>
      rule.itemId == 'manh_gom_su_thuy_tinh_vo'
          ? 'Mảnh thủy tinh hoặc gốm sứ vỡ'
          : rule.primaryNameVi;

  Widget _retryView() => ListView(padding: const EdgeInsets.all(24), children: [
        Text(AppStrings.unsureTitle,
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(_guesses.isEmpty ? AppStrings.unsureNoGuess : AppStrings.unsureGuessPrompt),
        const SizedBox(height: 16),
        for (final rule in _guesses)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => _pickGuess(rule),
              child: Row(children: [
                Expanded(child: Text(_guessName(rule))),
                const Icon(Icons.chevron_right),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        Text(AppStrings.unsureOtherWays,
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        FilledButton.icon(
            icon: const Icon(Icons.list_alt),
            onPressed: _openOfflineSearch,
            label: const Text(AppStrings.catalogFromUnsure)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: _returnToCamera,
            label: const Text('Chụp lại')),
        if (_isCameraInitialized && !_isFlashOn)
          TextButton(
              onPressed: () async {
                await _toggleFlash();
                if (mounted) _returnToCamera();
              },
              child: const Text('Chỗ tối? Bật đèn và chụp lại')),
      ]);

  Widget _scanner() => Column(children: [
        Expanded(
            child: Stack(fit: StackFit.expand, children: [
          if (_isCameraInitialized && _controller != null)
            CameraPreview(_controller!),
          Center(
              child: FractionallySizedBox(
                  widthFactor: .66,
                  heightFactor: .66,
                  child: Center(
                      child: AspectRatio(
                          aspectRatio: 1,
                          child:
                              CustomPaint(painter: const _FramePainter()))))),
          if (!_isCameraInitialized && _statusMessage != null)
            Center(
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 44),
                    child: Text(_statusMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)))),
          Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                  margin: const EdgeInsets.all(12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12)),
                  child: _isListeningVoice
                      ? Semantics(
                          liveRegion: true,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.mic, color: Colors.white, size: 20),
                              SizedBox(width: 6),
                              Text('Đang nghe… nói tên món, vd “pin tiểu”',
                                  style: TextStyle(color: Colors.white70)),
                            ]),
                            if (_voicePartial.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text('“$_voicePartial”',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ]))
                      : const Text(AppStrings.cameraPrompt,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white)))),
        ])),
        ColoredBox(
            color: const Color(0xff141412),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _control(_isListeningVoice ? 'Dừng' : 'Nói', Icons.mic,
                          _onVoiceSearch),
                      _control(_busy ? 'Đang quét' : 'Chụp', Icons.camera_alt,
                          _onCapture,
                          shutter: true),
                      _control(AppStrings.catalogButton, Icons.list_alt,
                          _openOfflineSearch),
                    ]))),
      ]);

  Widget _control(String label, IconData icon, VoidCallback action,
      {bool shutter = false}) {
    return Flexible(
        child: Semantics(
            button: true,
            child: InkWell(
                onTap: _busy ? null : action,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: shutter ? 76 : 48,
                          height: shutter ? 76 : 48,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  shutter ? Colors.transparent : Colors.white12,
                              border: shutter
                                  ? Border.all(color: Colors.white, width: 3)
                                  : null),
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: shutter
                                      ? AppColors.background
                                      : Colors.transparent),
                              child: Icon(icon,
                                  color: shutter
                                      ? AppColors.textPrimary
                                      : Colors.white))),
                      const SizedBox(height: 5),
                      Text(label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white)),
                    ])))));
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, 26)
      ..lineTo(0, 10)
      ..quadraticBezierTo(0, 0, 10, 0)
      ..lineTo(26, 0);
    canvas.save();
    for (var i = 0; i < 4; i++) {
      paint
        ..color = Colors.black38
        ..strokeWidth = 5;
      canvas.drawPath(path, paint);
      paint
        ..color = AppColors.background
        ..strokeWidth = 3;
      canvas.drawPath(path, paint);
      canvas.translate(size.width, 0);
      canvas.rotate(1.5707963267948966);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}
