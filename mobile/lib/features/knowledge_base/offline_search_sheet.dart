import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'waste_rule_model.dart';
import 'waste_rule_repository.dart';

/// Bottom Sheet tìm kiếm vật phẩm ngoại tuyến trên toàn bộ 20 lớp trong `rules.json`.
/// Hỗ trợ gõ tiếng Việt có dấu ("vỏ chuối") lẫn không dấu ("vo chuoi").
class OfflineSearchSheet extends StatefulWidget {
  final WasteRuleRepository repository;
  final ValueChanged<WasteRuleItem> onRuleSelected;

  const OfflineSearchSheet({
    super.key,
    required this.repository,
    required this.onRuleSelected,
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
    _results = widget.repository.rules;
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
    final maxHeight = MediaQuery.of(context).size.height * 0.78;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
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
              const Text(
                'Tra cứu rác ngoại tuyến (20 nhóm chuẩn)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: 'Ví dụ: vỏ chuối, hộp sữa, pin tiểu, bã cà phê...',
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
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          final dotColor = item.isHazardous
                              ? AppColors.hazardous
                              : item.defaultStream.color;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            minVerticalPadding: 10,
                            leading: CircleAvatar(
                              radius: 10,
                              backgroundColor: dotColor,
                            ),
                            title: Text(
                              item.primaryNameVi,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              item.requiresClarification
                                  ? '${item.defaultStream.displayName} • Có hỏi trạng thái'
                                  : (item.isHazardous
                                      ? 'Chất thải nguy hại'
                                      : item.defaultStream.displayName),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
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
