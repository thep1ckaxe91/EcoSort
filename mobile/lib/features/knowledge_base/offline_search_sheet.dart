import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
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

class _OfflineSearchSheetState extends State<OfflineSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  late List<WasteRuleItem> _results;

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
                widget.title ?? 'Bạn muốn phân loại món gì?',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                autofocus: widget.suggestions == null,
                controller: _controller,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: 'Ví dụ: hộp sữa, kính vỡ',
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
              const SizedBox(height: 12),
              Expanded(
                child: _results.isEmpty
                    ? const Center(
                        child: Text(
                          'Không tìm thấy vật phẩm phù hợp.\nHãy thử từ khóa ngắn hơn (vd: nhựa, giấy, pin).',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          return ListTile(
                            tileColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side:
                                    const BorderSide(color: AppColors.outline)),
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
                          );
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
