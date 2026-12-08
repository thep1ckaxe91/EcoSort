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
  bool _isFlashOn = false;
  bool _isListeningVoice = false;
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
      debugPrint('[CameraView] TFLite unavailable ($e), falling back to MockWasteClassifier.');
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
        debugPrint('[CameraView] Error initializing UserSettingsRepository: $e');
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
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _classifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cameraController = _controller;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
      if (mounted) {
        setState(() {
          _controller = null;
          _isCameraInitialized = false;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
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
    final repo = _settingsRepository ??
        UserSettingsRepository(InMemoryKeyValueStore());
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

  void _openOfflineSearch() {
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
      builder: (_) => OfflineSearchSheet(
        repository: ruleRepo,
        onRuleSelected: (rule) => _handleResolvedRule(
          ruleRepo: ruleRepo,
          rule: rule,
          confidence: 1.0,
        ),
      ),
    );
  }

  Future<void> _onVoiceSearch() async {
    final ruleRepo = _ruleRepository;
    if (ruleRepo == null) {
      _showNotice(AppStrings.voiceFeatureNotice);
      return;
    }

    if (_isListeningVoice) {
      await _asrService.stopListening();
      if (mounted) setState(() => _isListeningVoice = false);
      return;
    }

    final started = await _asrService.startListening(
      onTranscript: (transcript) {
        if (!mounted) return;
        setState(() => _isListeningVoice = false);
        final match = VoiceQueryResolver(ruleRepo).resolve(transcript);
        if (match.matchedRule == null) {
          _showNotice('Chưa nhận rõ món "$transcript". Thử mở tìm kiếm nhé.');
          return;
        }
        _handleResolvedRule(
          ruleRepo: ruleRepo,
          rule: match.matchedRule!,
          confidence: 1.0,
          inferredIsClean: match.inferredIsClean,
          inferredHasFood: match.inferredHasFood,
        );
      },
    );

    if (!mounted) return;
    if (started) {
      setState(() => _isListeningVoice = true);
      _showNotice(
        'Đang nghe tiếng Việt... Hãy nói tên vật phẩm.',
        duration: const Duration(seconds: 3),
      );
    } else {
      _showNotice('Micro chưa sẵn sàng. Bạn có thể bấm biểu tượng Tìm kiếm ở góc trên.');
    }
  }

  void _showBenchmarkDialog() {
    final summary = _benchmarkLogger.summarize();
    final totalReports = _feedbackRepository?.loadAllReports().length ?? 0;
    final pendingReports = _feedbackRepository?.getPendingReports().length ?? 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hiệu năng & Nhật ký Offline (v2)'),
        content: Text(
          'Số mẫu đã đo: ${summary.sampleCount}\n'
          'Inference p50 / p95: ${summary.p50InferenceMs.toStringAsFixed(1)} ms / ${summary.p95InferenceMs.toStringAsFixed(1)} ms\n'
          'Tổng thời gian p95: ${summary.p95TaskTimeMs.toStringAsFixed(0)} ms\n'
          'Mẫu < 60% tin cậy: ${summary.lowConfidenceCount}\n'
          'Đạt mục tiêu <= 200ms: ${summary.meetsInferenceLatencyTarget ? "ĐẠT" : "CHƯA CÓ MẪU / VƯỢT"}\n'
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
    final result = await _classifier.classifyImage(imageInput ?? 'mock_capture.jpg');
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
      _showNotice(
        'Hình ảnh chưa đủ rõ nét. Vui lòng chụp lại gần hơn hoặc bật đèn Flash.',
      );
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
  }) {
    final itemName = rule.commonNamesVi.isNotEmpty
        ? rule.commonNamesVi.first
        : AppStrings.sampleItemTetraPak;

    if (rule.requiresClarification && inferredIsClean == null) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => ClarificationDialog(
          itemName: itemName,
          promptMessage: rule.clarificationQuestionVi,
          onStateSelected: (state) {
            final decision = ruleRepo.resolvePhysicalState(rule, state);
            _displayDecision(
              itemName: itemName,
              decision: decision,
              confidence: confidence,
            );
          },
        ),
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
      );
    }
  }

  Future<void> _displayDecision({
    required String itemName,
    required ResolvedWasteDecision decision,
    required double confidence,
  }) async {
    if (!mounted) return;

    // Ghi nhận thành tích Eco-Streak ngoại tuyến (US-05)
    final updatedStreak = await _streakRepository?.recordConfirmedSort(
      itemName: itemName,
      stream: decision.stream,
      classIndex: decision.item.classIndex,
      itemId: decision.item.itemId,
      confidence: confidence,
    );

    if (!mounted) return;
    setState(() {
      if (updatedStreak != null) {
        _streakSummary = updatedStreak;
      }
      _currentResult = ResultCard(
        itemName: itemName,
        stream: decision.stream,
        instructions: decision.instructionsVi,
        autoSpeak: _settings.autoSpeakEnabled,
        isHazardous: decision.isHazardous,
        legalCitation: decision.legalCitation,
        confidence: confidence < 1.0 ? confidence : null,
        ttsText: decision.ttsReadoutVi,
        onClose: () {
          if (mounted) setState(() => _currentResult = null);
        },
        onReportWrong: () => _handleReportWrong(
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
      barrierDismissible: false,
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
    final feedbackRepo = _feedbackRepository;
    if (feedbackRepo != null) {
      if (!feedbackRepo.hasPrivacyOptIn) {
        final granted = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Đồng ý gửi phản hồi ẩn danh?'),
            content: const Text(
              'Phản hồi chỉ lưu nhãn phân loại ẩn danh (không lưu khuôn mặt hay dữ liệu cá nhân) '
              'để cải thiện độ chính xác của EcoSort.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Đồng ý'),
              ),
            ],
          ),
        );
        if (granted != true) return;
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

    _showNotice('Cảm ơn bạn! Phản hồi phân loại sai đã được ghi nhận ngoại tuyến.');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScaler = TextScaler.linear(_settings.textScaleFactor);
    final streak = _streakSummary;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: effectiveScaler),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: GestureDetector(
            onLongPress: _showBenchmarkDialog,
            child: const Text(AppStrings.appName),
          ),
          centerTitle: false,
          actions: [
            if (streak != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.foodWasteLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${streak.dailyStreak}d · ${streak.ecoPoints}đ',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.foodWasteDark,
                      ),
                    ),
                  ),
                ),
              ),
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Tra cứu ngoại tuyến',
              onPressed: _openOfflineSearch,
            ),
            IconButton(
              icon: Icon(
                Icons.accessibility_new,
                color: _settings.elderlyModeEnabled
                    ? AppColors.recyclable
                    : AppColors.textPrimary,
              ),
              tooltip: 'Chế độ Người cao tuổi (chữ to & tự động đọc)',
              onPressed: _toggleElderlyMode,
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Lớp hiển thị Camera Preview (hoặc Mock HUD khi không có phần cứng)
            if (_isCameraInitialized && _controller != null)
              CameraPreview(_controller!)
            else
              Container(
                color: Colors.black87,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      _statusMessage ?? AppStrings.cameraPrompt,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ),
                ),
              ),

            // 2. Khung ngắm Viewfinder HUD (Viền tương phản cao, bóng đổ nhẹ chống chói trên vật sáng)
            Center(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.75,
                height: MediaQuery.of(context).size.width * 0.75,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2.5),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),

            // 3. Chỉ dẫn chữ to cho người cao tuổi (WCAG 2.1 AA)
            Positioned(
              top: 24,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  AppStrings.cameraPrompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // 4. Thẻ kết quả phân loại rác
            if (_currentResult != null)
              Positioned(
                bottom: 130,
                left: 16,
                right: 16,
                child: _currentResult!,
              ),

            // 5. Cụm điều khiển ở đáy màn hình theo Wireframe HCI
            Positioned(
              bottom: 30,
              left: 24,
              right: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Nút Flash (duy nhất ở cụm điều khiển dưới)
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      iconSize: 28,
                      icon: Icon(
                        _isFlashOn ? Icons.flash_on : Icons.flash_off,
                        color: _isFlashOn ? Colors.yellow : Colors.white,
                      ),
                      tooltip: AppStrings.cameraFlash,
                      onPressed: _toggleFlash,
                    ),
                  ),

                  // Nút chụp to ở giữa (HCI Accessibility >= 72dp)
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: FloatingActionButton(
                      backgroundColor: AppColors.foodWaste,
                      elevation: 6,
                      tooltip: AppStrings.captureButtonTooltip,
                      onPressed: _onCapture,
                      shape: const CircleBorder(),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 38),
                    ),
                  ),

                  // Nút trợ năng / Giọng nói (Voice ASR)
                  Container(
                    decoration: BoxDecoration(
                      color: _isListeningVoice ? AppColors.recyclable : Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      iconSize: 28,
                      icon: const Icon(Icons.mic, color: Colors.white),
                      tooltip: AppStrings.voiceInputTooltip,
                      onPressed: _onVoiceSearch,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
