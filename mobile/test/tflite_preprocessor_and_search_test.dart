import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:ecosort/core/asr/asr_service.dart';
import 'package:ecosort/core/benchmark/inference_benchmark_logger.dart';
import 'package:ecosort/core/constants/app_colors.dart';
import 'package:ecosort/core/settings/user_settings_repository.dart';
import 'package:ecosort/core/storage/key_value_store.dart';
import 'package:ecosort/features/camera/camera_view.dart';
import 'package:ecosort/features/classifier/tflite_waste_classifier.dart';
import 'package:ecosort/features/classifier/waste_classifier.dart';
import 'package:ecosort/features/feedback/feedback_repository.dart';
import 'package:ecosort/features/history/eco_streak_repository.dart';
import 'package:ecosort/features/knowledge_base/offline_search_sheet.dart';
import 'package:ecosort/features/knowledge_base/waste_rule_model.dart';
import 'package:ecosort/features/knowledge_base/waste_rule_repository.dart';
import 'package:ecosort/features/result/result_card.dart';

class _MockTestAsrEngine implements AsrEngine {
  @override
  bool get isListening => false;

  @override
  Future<bool> initialize({
    ValueChanged<String>? onStatus,
    ValueChanged<dynamic>? onError,
  }) async =>
      true;

  @override
  Future<void> listen({
    required String localeId,
    required ValueChanged<String> onTranscript,
    Duration listenFor = const Duration(seconds: 6),
    ValueChanged<String>? onPartial,
    ValueChanged<List<String>>? onFinalAlternates,
  }) async {
    onTranscript('hộp sữa giấy đã rửa sạch');
  }

  @override
  Future<void> stop() async {}
}

void main() {
  late WasteRuleRepository fullRepo;

  setUpAll(() {
    final jsonStr = File('assets/kb/rules.json').readAsStringSync();
    fullRepo = WasteRuleRepository.fromJsonString(jsonStr);
  });

  group('TFLite Preprocessing & UI Integration Tests', () {
    test('preprocessImageBytesToFloat32 outputs [224*224*3] RGB in [0, 255]', () {
      final sample = img.Image(width: 64, height: 64);
      for (final p in sample) {
        p
          ..r = 200
          ..g = 100
          ..b = 50;
      }
      final pngBytes = Uint8List.fromList(img.encodePng(sample));
      final tensor = TfliteWasteClassifier.preprocessImageBytesToFloat32(pngBytes);

      expect(tensor.length, 224 * 224 * 3);
      expect(tensor[0], closeTo(200.0, 1.0));
      expect(tensor[1], closeTo(100.0, 1.0));
      expect(tensor[2], closeTo(50.0, 1.0));
    });

    test('preprocessImageBytesToFloat32 center-crops rectangular frames to square', () {
      // Wide 120x60 frame: center 60x60 is red (240, 10, 10), outer bands are blue (10, 10, 240).
      final rect = img.Image(width: 120, height: 60);
      for (var y = 0; y < 60; y++) {
        for (var x = 0; x < 120; x++) {
          final isCenter = x >= 30 && x < 90;
          rect.setPixelRgb(
            x,
            y,
            isCenter ? 240 : 10,
            10,
            isCenter ? 10 : 240,
          );
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(rect));
      final tensor = TfliteWasteClassifier.preprocessImageBytesToFloat32(pngBytes);

      expect(tensor.length, 224 * 224 * 3);
      // Corner and center pixels after square center-crop should retain red channel, not blue edges.
      expect(tensor[0], greaterThan(220.0));
      expect(tensor[2], lessThan(25.0));
      final midOffset = (112 * 224 + 112) * 3;
      expect(tensor[midOffset], greaterThan(220.0));
      expect(tensor[midOffset + 2], lessThan(25.0));
    });

    testWidgets('ResultCard renders hazardous warning (#B42318), confidence, and legal citation',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ResultCard(
              itemName: 'Pin tiểu đã dùng',
              stream: WasteStream.residualWaste,
              instructions: 'Không vứt lẫn rác thường.',
              isHazardous: true,
              confidence: 0.91,
              legalCitation: 'CV 9368/BTNMT-KSONMT, mục 3.1.3',
            ),
          ),
        ),
      );

      expect(find.text('Chất thải nguy hại'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('Để riêng, không bỏ lẫn'), findsOneWidget);
      expect(find.text('Tin cậy: 91%'), findsNothing);
      await tester.tap(find.text('Vì sao?'));
      await tester.pumpAndSettle();
      expect(find.text('Tin cậy: 91%'), findsOneWidget);
      expect(find.text('CV 9368/BTNMT-KSONMT, mục 3.1.3'), findsOneWidget);

      final banner = tester.widget<Container>(
        find.ancestor(of: find.text('Để riêng, không bỏ lẫn'), matching: find.byType(Container)).first,
      );
      expect((banner.decoration! as BoxDecoration).color, AppColors.hazardous);
    });

    testWidgets('OfflineSearchSheet filters Vietnamese queries with diacritics',
        (tester) async {
      WasteRuleItem? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineSearchSheet(
              repository: fullRepo,
              onRuleSelected: (r) => selected = r,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'bã cà phê');
      await tester.pumpAndSettle();

      expect(find.text('Bã trà'), findsOneWidget);
      await tester.tap(find.text('Bã trà'));
      await tester.pumpAndSettle();

      expect(selected?.itemId, 'ba_tra_ca_phe');
    });

    testWidgets(
        'CameraView supports Search, Elderly Mode toggle, Voice ASR, and Benchmark logging',
        (tester) async {
      final store = InMemoryKeyValueStore();
      final settingsRepo = UserSettingsRepository(store);
      final streakRepo = EcoStreakRepository(store);
      final feedbackRepo = FeedbackRepository(store);
      final logger = InferenceBenchmarkLogger();
      final asr = AsrService()..setEngineForTesting(_MockTestAsrEngine());
      final classifier = MockWasteClassifier(defaultLabel: 'pin_da_qua_su_dung');

      await tester.pumpWidget(
        MaterialApp(
          home: CameraView(
            classifier: classifier,
            ruleRepository: fullRepo,
            streakRepository: streakRepo,
            feedbackRepository: feedbackRepo,
            settingsRepository: settingsRepo,
            asrService: asr,
            benchmarkLogger: logger,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Toggle Elderly Mode
      await tester.tap(find.text('Chữ lớn'));
      await tester.pumpAndSettle();
      expect(settingsRepo.load().elderlyModeEnabled, isTrue);

      // 2. Voice ASR direct state match ('hộp sữa giấy đã rửa sạch' -> Recyclable)
      await tester.tap(find.byIcon(Icons.mic));
      await tester.pumpAndSettle();
      expect(find.text('Vỏ hộp sữa giấy'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Quét món khác'), 200,
          scrollable: find
              .descendant(
                  of: find.byType(ResultCard), matching: find.byType(Scrollable))
              .first);
      await tester.ensureVisible(find.text('Quét món khác'));
      await tester.tap(find.text('Quét món khác'));
      await tester.pumpAndSettle();

      // 3. Capture records benchmark sample and shows hazardous battery card
      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pumpAndSettle();
      expect(find.text('Pin tiểu đã dùng'), findsOneWidget);
      expect(find.text('Chất thải nguy hại'), findsOneWidget);
      expect(logger.samples.length, 1);
    });
  });
}
