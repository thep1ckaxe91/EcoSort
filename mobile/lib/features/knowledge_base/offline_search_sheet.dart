import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import 'waste_rule_model.dart';
import 'waste_rule_repository.dart';

/// Bottom Sheet tìm kiếm vật phẩm ngoại tuyến trên toàn bộ 20 lớp trong `rules.json`.
/// Hỗ trợ gõ tiếng Việt có dấu ("vỏ chuối") lẫn không dấu ("vo chuoi").
class OfflineSearchSheet extends StatefulWidget {
  final WasteRuleRepository repository;
  final ValueChanged<WasteRuleItem> onRuleSelected;

  /// Chữ điền sẵn (vd câu app vừa nghe được) để người dùng sửa thay vì gõ lại.
  final String? initialQuery;

  /// Danh sách gợi ý thay cho kết quả tìm kiếm ban đầu (vd các món nghe gần giống).
  final List<WasteRuleItem>? suggestions;

  /// Tiêu đề thay thế, vd "Ý bạn là món nào?".
  final String? title;

  const OfflineSearchSheet({
    super.key,
    required this.repository,
    required this.onRuleSelected,
    this.initialQuery,
    this.suggestions,
    this.title,
  });

  @override
  State<OfflineSearchSheet> createState() => _OfflineSearchSheetState();
}

/// Nút lọc theo nhóm trong Danh mục rác.
enum CatalogFilter { all, recyclable, food, residual, hazardous }

/// Lớp [item] có thuộc nhóm [filter] không. Lớp có hỏi thêm thuộc **mọi nhóm**
/// mà một nhánh của nó có thể ra (vd chai PET: Tái chế và Rác khác).
bool catalogFilterMatches(WasteRuleItem item, CatalogFilter filter) {
  bool hazardousBranch(StateRuleBranch b) =>
      item.isHazardous || b.isHazardousBranch;
  bool anyStream(WasteStream s) => item.stateRules
      .any((b) => !hazardousBranch(b) && b.resolvedStream == s);
  switch (filter) {
    case CatalogFilter.all:
      return true;
    case CatalogFilter.recyclable:
      return anyStream(WasteStream.recyclable);
    case CatalogFilter.food:
      return anyStream(WasteStream.foodWaste);
    case CatalogFilter.residual:
      return anyStream(WasteStream.residualWaste);
    case CatalogFilter.hazardous:
      return item.stateRules.any(hazardousBranch);
  }
}

class _OfflineSearchSheetState extends State<OfflineSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  late List<WasteRuleItem> _results;
  CatalogFilter _filter = CatalogFilter.all;

  /// Danh sách gợi ý (vd món nghe gần giống) thì không lọc theo nhóm.
  bool get _showFilters => widget.suggestions == null;

  List<WasteRuleItem> get _visibleResults => _showFilters
      ? _results
          .where((item) => catalogFilterMatches(item, _filter))
          .toList(growable: false)
      : _results;

  static const Map<CatalogFilter, String> _filterLabels = {
    CatalogFilter.all: AppStrings.filterAll,
    CatalogFilter.recyclable: AppStrings.filterRecyclable,
    CatalogFilter.food: AppStrings.filterFood,
    CatalogFilter.residual: AppStrings.filterResidual,
    CatalogFilter.hazardous: AppStrings.filterHazardous,
  };

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialQuery ?? '';
    _results = widget.suggestions ??
        (_controller.text.isEmpty
            ? widget.repository.rules
            : widget.repository.search(_controller.text));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    setState(() {
      _results = widget.repository.search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight =
        MediaQuery.sizeOf(context).height * (keyboard > 0 ? 1.0 : 0.78);
    final visible = _visibleResults;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            keyboard + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title ??
                    AppStrings.catalogTitle(widget.repository.rules.length),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                // Mở từ nút Danh mục: không bật bàn phím để thấy cả danh sách.
                // Chỉ tự focus khi có chữ điền sẵn cần sửa (vd câu app nghe được).
                autofocus:
                    widget.suggestions == null && widget.initialQuery != null,
                controller: _controller,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: AppStrings.catalogSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _controller.clear();
                            _onQueryChanged('');
                          },
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (_showFilters) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final entry in _filterLabels.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: _filter == entry.key,
                        onSelected: (_) =>
                            setState(() => _filter = entry.key),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: visible.isEmpty
                    ? const Center(
                        child: Text(
                          'Không tìm thấy vật phẩm phù hợp.\nHãy thử từ khóa ngắn hơn (vd: nhựa, giấy, pin).',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          // Nền và viền đặt trên Material riêng của từng dòng
                          // (không dùng tileColor/shape của ListTile): ListTile
                          // vẽ nền lên Material của cả bảng nên khi cuộn, khung
                          // dòng bị lộ ra sau ô tìm kiếm và hàng chip.
                          return Material(
                            key: ValueKey('catalogTile_${item.itemId}'),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side:
                                    const BorderSide(color: AppColors.outline)),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            minVerticalPadding: 10,
                            title: Text(
                              item.itemId == 'manh_gom_su_thuy_tinh_vo'
                                  ? 'Mảnh thủy tinh hoặc gốm sứ vỡ'
                                  : item.primaryNameVi,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.pop(context);
                              widget.onRuleSelected(item);
                            },
                          ));
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
