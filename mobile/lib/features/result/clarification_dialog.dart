import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../knowledge_base/waste_rule_model.dart';

class ClarificationDialog extends StatelessWidget {
  final String itemName;
  final ValueChanged<PhysicalState>? onStateSelected;
  final WasteRuleItem? rule;
  final ValueChanged<StateRuleBranch>? onBranchSelected;
  final String? promptMessage;
  final VoidCallback? onRetake;
  final VoidCallback? onReportWrong;

  const ClarificationDialog({
    super.key,
    required this.itemName,
    this.onStateSelected,
    this.promptMessage,
    this.rule,
    this.onBranchSelected,
    this.onRetake,
    this.onReportWrong,
  }) : assert(onStateSelected != null ||
            (rule != null && onBranchSelected != null));

  @override
  Widget build(BuildContext context) {
    Widget choice(String label, VoidCallback select, {String? picture}) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            minimumSize: const Size.fromHeight(56),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            side: const BorderSide(color: AppColors.outline),
          ),
          onPressed: () {
            Navigator.pop(context);
            select();
          },
          child: Row(children: [
            if (picture != null) ...[
              Image.asset(picture, width: 44, height: 44),
              const SizedBox(width: 12),
            ],
            Expanded(child: Text(label)),
            const Icon(Icons.chevron_right),
          ]),
        ),
      );
    }

    return AlertDialog(
      scrollable: true,
      title: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Expanded(child: Text(AppStrings.dialogTitle)),
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: AppStrings.closeButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
      ]),
      content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(itemName, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Text(
            rule?.clarificationQuestionVi ??
                promptMessage ??
                AppStrings.dialogPromptDefault,
            style: Theme.of(context).textTheme.titleLarge),
        if (rule != null)
          for (final branch in rule!.stateRules)
            choice(branch.uiOptionLabelVi, () => onBranchSelected!(branch),
                picture: rule!.itemId == 'thung_bia_carton'
                    ? 'assets/illustrations/${branch.isClean ? "cleanbox" : "dirtybox"}.png'
                    : null)
        else ...[
          choice(AppStrings.optionClean,
              () => onStateSelected!(PhysicalState.clean)),
          choice(AppStrings.optionDirty,
              () => onStateSelected!(PhysicalState.dirty)),
        ],
      ]),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        if (onReportWrong != null)
          TextButton.icon(
            icon: const Icon(Icons.flag_outlined),
            label: const Text(AppStrings.reportWrongShort),
            onPressed: () {
              Navigator.pop(context);
              onReportWrong!();
            },
          ),
        TextButton.icon(
          icon: const Icon(Icons.camera_alt_outlined),
          label: const Text(AppStrings.retakeButton),
          onPressed: () {
            Navigator.pop(context);
            onRetake?.call();
          },
        ),
      ],
    );
  }
}
