import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecosort/core/constants/app_strings.dart';
import 'package:ecosort/core/tts/tts_service.dart';
import 'package:ecosort/core/storage/key_value_store.dart';
import 'package:ecosort/features/camera/camera_view.dart';
import 'package:ecosort/features/classifier/waste_classifier.dart';
import 'package:ecosort/features/feedback/feedback_repository.dart';
import 'package:ecosort/features/history/eco_streak_repository.dart';
import 'package:ecosort/features/knowledge_base/offline_search_sheet.dart';
import 'package:ecosort/features/knowledge_base/waste_rule_model.dart';
import 'package:ecosort/features/knowledge_base/waste_rule_repository.dart';
import 'package:ecosort/features/result/result_card.dart';

/// Engine TTS giả: ghi lại các câu được đọc để kiểm tra nội dung.
class _RecordingTtsEngine implements TtsEngine {
  final List<String> spokenTexts = [];

  @override
  Future<void> configureVietnamese({required double speechRate}) async {}

  @override
  Future<void> speak(String text) async => spokenTexts.add(text);

  @override
  Future<void> stop() async {}

  @override
  void setLifecycleHandlers({
    required VoidCallback onComplete,
    required VoidCallback onCancel,
    required ValueChanged<dynamic> onError,
  }) {}
}

void main() {
  late WasteRuleRepository repo;
  late _RecordingTtsEngine tts;

  setUpAll(() {
    repo = WasteRuleRepository.fromJsonString(
        File('assets/kb/rules.json').readAsStringSync());
  });

  setUp(() {
    tts = _RecordingTtsEngine();
    TtsService().setEngineForTesting(tts);
  });

  Widget card(ResolvedWasteDecision d) => MaterialApp(
        home: Scaffold(
          body: ResultCard(
            itemName: d.itemNameVi,
            stream: d.stream,
            instructions: d.instructionsVi,
            isHazardous: d.isHazardous,
            ttsText: d.ttsReadoutVi,
            keepTip: d.keepTipVi,
            keepDetail: d.keepDetailVi,
          ),
        ),
      );

  ResolvedWasteDecision clean(String id) =>
      repo.resolveState(repo.lookupById(id)!, isClean: true, hasFood: false);
  ResolvedWasteDecision dirty(String id) =>
      repo.resolveState(repo.lookupById(id)!, isClean: false, hasFood: true);

  group('Model: keep_tip_vi / keep_detail_vi (schema 1.2.0)', () {
    test('reads 14 branches with keep fields from assets/kb/rules.json', () {
      expect(repo.schemaVersion, '1.2.0');
      final withTip = [
        for (final item in repo.rules)
          for (final b in item.stateRules)
            if (b.keepTipVi != null) '${item.itemId}:${b.keepTipVi}',
      ];
      expect(withTip.length, 14);
      expect(clean('chai_nhua_pet').keepTipVi,
          'Có thể gom bán ve chai hoặc cắt làm chậu cây.');
      expect(dirty('chai_nhua_pet').keepTipVi, isNull);
      expect(repo.lookupById('pin_da_qua_su_dung')!.stateRules.first.keepTipVi,
          isNull);
    });

    test('branch JSON without keep fields still parses (schema 1.1.0 data)', () {
      final branch = StateRuleBranch.fromJson(const {
        'is_clean': true,
        'has_food': false,
        'ui_option_label_vi': 'Mặc định',
        'resolved_stream': 'recyclable',
        'legal_citation': 'CV 9368, mục 1.2.1',
        'actionable_instructions_vi': 'Bỏ vào thùng Rác tái chế.',
        'tts_readout_vi': 'Hãy bỏ vào thùng rác tái chế.',
      });
      expect(branch.keepTipVi, isNull);
      expect(branch.keepDetailVi, isNull);
    });
  });

  group('ResultCard: khung Ngoài bỏ thùng & TTS', () {
    testWidgets('clean PET shows keep box, expands and collapses',
        (tester) async {
      final d = clean('chai_nhua_pet');
      await tester.pumpWidget(card(d));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('keepBox')), findsOneWidget);
      expect(find.text(AppStrings.keepTitle), findsOneWidget);
      expect(find.text(d.keepTipVi!), findsOneWidget);
      expect(find.byKey(const Key('keepDetail')), findsNothing);

      await tester.ensureVisible(find.text(AppStrings.keepShowMore));
      await tester.tap(find.text(AppStrings.keepShowMore));
      await tester.pumpAndSettle();
      expect(find.text(d.keepDetailVi!), findsOneWidget);
      expect(find.text(AppStrings.keepShowLess), findsOneWidget);

      await tester.tap(find.text(AppStrings.keepShowLess));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('keepDetail')), findsNothing);
    });

    testWidgets(
        '"Nghe hướng dẫn" reads tts_readout_vi + "Ngoài bỏ thùng: <tip>", never the detail',
        (tester) async {
      final d = clean('chai_nhua_pet');
      await tester.pumpWidget(card(d));
      await tester.pumpAndSettle();

      // Mở rộng trước để chắc chắn phần chi tiết vẫn không bị đọc
      await tester.ensureVisible(find.text(AppStrings.keepShowMore));
      await tester.tap(find.text(AppStrings.keepShowMore));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nghe hướng dẫn'));
      await tester.pumpAndSettle();

      expect(tts.spokenTexts.last,
          'Đây là chai nhựa sạch, hãy bóp dẹt và bỏ vào thùng rác tái chế. '
          'Ngoài bỏ thùng: Có thể gom bán ve chai hoặc cắt làm chậu cây.');
      expect(tts.spokenTexts.last.contains(d.keepDetailVi!), isFalse);
    });

    testWidgets('dirty PET, battery and foam box: no keep box, TTS unchanged',
        (tester) async {
      for (final d in [
        dirty('chai_nhua_pet'),
        clean('pin_da_qua_su_dung'),
        clean('hop_xop_dung_thuc_an'),
      ]) {
        await tester.pumpWidget(card(d));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('keepBox')), findsNothing,
            reason: d.item.itemId);

        await tester.tap(find.text('Nghe hướng dẫn'));
        await tester.pumpAndSettle();
        expect(tts.spokenTexts.last, d.ttsReadoutVi, reason: d.item.itemId);
      }
    });

    testWidgets('leftover food uses the new generalized rule (P1)',
        (tester) async {
      final d = clean('thuc_an_thua_com_canh');
      expect(d.instructionsVi,
          startsWith('Tách riêng hộp, túi, màng bọc đựng ngoài.'));
      await tester.pumpWidget(card(d));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nghe hướng dẫn'));
      await tester.pumpAndSettle();
      expect(tts.spokenTexts.last,
          'Đây là thức ăn thừa, hãy chắt ráo nước, buộc kín và bỏ vào thùng rác thực phẩm. '
          'Ngoài bỏ thùng: Phần còn ăn được thì bảo quản tủ lạnh ăn tiếp.');
    });

    testWidgets('large text (Chữ lớn) does not overflow the keep box',
        (tester) async {
      // Màn hình cỡ điện thoại (412 x 915 dp) thay cho mặc định 800 x 600
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final d = clean('hop_sua_giay');
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: card(d),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(AppStrings.keepShowMore), 100,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(AppStrings.keepShowMore));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.keepShowMore));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('keepDetail')), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Chữ lớn + phần mở rộng làm thẻ dài: cuộn tới nút "Ẩn bớt"
      await tester.ensureVisible(find.text(AppStrings.keepShowLess));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final button = tester.getSize(find.ancestor(
          of: find.text(AppStrings.keepShowLess),
          matching: find.byWidgetPredicate((w) => w is TextButton)));
      expect(button.height, greaterThanOrEqualTo(48));
    });
  });

  group('Danh mục (thay cho Gõ tên)', () {
    Future<void> pumpSheet(WidgetTester tester, {ValueChanged<WasteRuleItem>? onSelect}) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OfflineSearchSheet(
            repository: repo,
            onRuleSelected: onSelect ?? (_) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    test('filter membership follows every possible branch', () {
      List<String> ids(CatalogFilter f) => [
            for (final r in repo.rules)
              if (catalogFilterMatches(r, f)) r.itemId
          ];
      expect(ids(CatalogFilter.all).length, 20);
      expect(ids(CatalogFilter.hazardous),
          unorderedEquals(['khau_trang_y_te', 'pin_da_qua_su_dung']));
      // Chai PET có thể ra Tái chế hoặc Rác khác
      expect(ids(CatalogFilter.recyclable), contains('chai_nhua_pet'));
      expect(ids(CatalogFilter.residual), contains('chai_nhua_pet'));
      // Pin chỉ thuộc Nguy hại, không lọt vào Rác khác
      expect(ids(CatalogFilter.residual), isNot(contains('pin_da_qua_su_dung')));
      expect(ids(CatalogFilter.food), contains('rau_cu_qua_thua'));
    });

    testWidgets('shows catalog title, hint and filter chips; no autofocus',
        (tester) async {
      await pumpSheet(tester);
      expect(find.text(AppStrings.catalogTitle(20)), findsOneWidget);
      expect(find.text(AppStrings.catalogSearchHint), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(5));
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autofocus, isFalse);
    });

    testWidgets('Nguy hại filter lists only battery and mask', (tester) async {
      await pumpSheet(tester);
      await tester.tap(find.text(AppStrings.filterHazardous));
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.text('Pin đã dùng'), findsOneWidget);
      expect(find.text('Khẩu trang y tế đã dùng'), findsOneWidget);
    });

    testWidgets('unsigned search still selects the rule', (tester) async {
      WasteRuleItem? selected;
      await pumpSheet(tester, onSelect: (r) => selected = r);
      await tester.enterText(find.byType(TextField), 'hop sua');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vỏ hộp sữa giấy'));
      await tester.pumpAndSettle();
      expect(selected?.itemId, 'hop_sua_giay');
    });

    testWidgets('CameraView bottom bar: "Danh mục" replaces "Gõ tên" and opens the catalog',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: CameraView(
          classifier: MockWasteClassifier(labels: ['lon_nhom']),
          ruleRepository: repo,
          streakRepository: EcoStreakRepository(InMemoryKeyValueStore()),
          feedbackRepository: FeedbackRepository(InMemoryKeyValueStore()),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Gõ tên'), findsNothing);
      expect(find.text(AppStrings.catalogButton), findsOneWidget);

      await tester.tap(find.text(AppStrings.catalogButton));
      await tester.pumpAndSettle();
      expect(find.byType(OfflineSearchSheet), findsOneWidget);
      expect(find.text(AppStrings.catalogTitle(20)), findsOneWidget);
    });

    Future<EcoStreakRepository> pumpCamera(WidgetTester tester,
        {MockWasteClassifier? classifier}) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final streak = EcoStreakRepository(InMemoryKeyValueStore());
      await tester.pumpWidget(MaterialApp(
        home: CameraView(
          classifier: classifier ?? MockWasteClassifier(labels: ['lon_nhom']),
          ruleRepository: repo,
          streakRepository: streak,
          feedbackRepository: FeedbackRepository(InMemoryKeyValueStore()),
        ),
      ));
      await tester.pumpAndSettle();
      return streak;
    }

    Future<void> pickFromCatalog(
        WidgetTester tester, String query, String name) async {
      await tester.tap(find.text(AppStrings.catalogButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), query);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    Future<void> scrollCardTo(WidgetTester tester, Finder target) =>
        tester.scrollUntilVisible(target, 200,
            scrollable: find
                .descendant(
                    of: find.byType(ResultCard),
                    matching: find.byType(Scrollable))
                .first);

    testWidgets(
        'catalog result: "Quay lại màn hình chính", no report button, no points',
        (tester) async {
      final streak = await pumpCamera(tester);
      await pickFromCatalog(tester, 'vo trung', 'Vỏ trứng gà');

      expect(find.byType(ResultCard), findsOneWidget);
      expect(tester.widget<ResultCard>(find.byType(ResultCard)).fromCatalog,
          isTrue);
      await scrollCardTo(tester, find.text(AppStrings.backToMainButton));
      expect(find.text(AppStrings.scanAgainButton), findsNothing);
      expect(find.text(AppStrings.reportWrongButton), findsNothing);
      // Tra cứu không phải một lượt phân loại
      expect(streak.getSummary().totalSorted, 0);
      expect(streak.getSummary().ecoPoints, 0);

      await tester.tap(find.text(AppStrings.backToMainButton));
      await tester.pumpAndSettle();
      expect(find.byType(ResultCard), findsNothing);
      expect(find.text(AppStrings.catalogButton), findsOneWidget);
    });

    testWidgets(
        'catalog item with question: dialog has no "Báo sai"; change answer adds no points',
        (tester) async {
      final streak = await pumpCamera(tester);
      await pickFromCatalog(tester, 'hop sua', 'Vỏ hộp sữa giấy');

      expect(find.text(AppStrings.reportWrongShort), findsNothing);
      await tester.tap(find.text('Đã rửa sạch / Khô ráo'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.reportWrongButton), findsNothing);

      // Đổi câu trả lời vẫn dùng được, kết quả mới vẫn là tra cứu
      await tester.tap(find.text('Đổi câu trả lời'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Còn cặn sữa / Chưa rửa'));
      await tester.pumpAndSettle();
      await scrollCardTo(tester, find.text(AppStrings.backToMainButton));
      expect(find.text(AppStrings.reportWrongButton), findsNothing);
      expect(streak.getSummary().totalSorted, 0);
    });

    testWidgets('camera result still shows "Quét món khác" and report button, and counts',
        (tester) async {
      final classifier = MockWasteClassifier(labels: ['vo_trung'])
        ..setMockResult(
            label: 'vo_trung',
            confidence: 0.95,
            inferenceTimeMs: 40,
            classIndex: 11);
      final streak = await pumpCamera(tester, classifier: classifier);
      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pumpAndSettle();
      await scrollCardTo(tester, find.text(AppStrings.reportWrongButton));
      expect(find.text(AppStrings.scanAgainButton), findsOneWidget);
      expect(find.text(AppStrings.backToMainButton), findsNothing);
      expect(streak.getSummary().totalSorted, 1);
    });

    testWidgets('catalog rows paint their own clipped background (no bleed over search box)',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OfflineSearchSheet(repository: repo, onRuleSelected: (_) {}),
        ),
      ));
      await tester.pumpAndSettle();
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
        // tileColor/shape của ListTile vẽ lên Material của cả bảng, không bị
        // danh sách cắt khi cuộn
        expect(tile.tileColor, isNull);
        expect(tile.shape, isNull);
      }
      final row = tester.widget<Material>(
          find.byKey(const ValueKey('catalogTile_chai_nhua_pet')));
      expect(row.color, Colors.white);
      expect(row.clipBehavior, Clip.antiAlias);

      // Cuộn hết danh sách: dòng nào trôi lên trên đều phải nằm dưới mép danh sách
      final listTop = tester.getTopLeft(find.byType(ListView)).dy;
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(listTop, greaterThan(tester.getBottomLeft(find.byType(TextField)).dy));
    });

    testWidgets('auto-speak follows Chữ lớn: off by default, on with it, off again after',
        (tester) async {
      await pumpCamera(tester);
      Future<bool> autoSpeakOfNextResult() async {
        await pickFromCatalog(tester, 'vo trung', 'Vỏ trứng gà');
        final card = tester.widget<ResultCard>(find.byType(ResultCard));
        await scrollCardTo(tester, find.text(AppStrings.backToMainButton));
        await tester.tap(find.text(AppStrings.backToMainButton));
        await tester.pumpAndSettle();
        return card.autoSpeak;
      }

      expect(await autoSpeakOfNextResult(), isFalse);
      await tester.tap(find.text('Chữ lớn'));
      await tester.pumpAndSettle();
      expect(await autoSpeakOfNextResult(), isTrue);
      await tester.tap(find.text('Chữ lớn'));
      await tester.pumpAndSettle();
      expect(await autoSpeakOfNextResult(), isFalse);
    });

    testWidgets('suggestion mode hides filter chips', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: OfflineSearchSheet(
            repository: repo,
            onRuleSelected: (_) {},
            suggestions: [repo.lookupById('lon_nhom')!],
            title: 'Ý bạn là món nào?',
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('Ý bạn là món nào?'), findsOneWidget);
    });
  });
}
