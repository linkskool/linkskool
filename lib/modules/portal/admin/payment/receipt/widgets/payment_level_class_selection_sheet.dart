import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class PaymentLevelClassSelectionSheet extends StatefulWidget {
  final List<PaymentLevel> levels;
  final List<PaymentClass> Function(int levelId) classesForLevel;
  final void Function(PaymentLevel level, PaymentClass classModel)
      onClassSelected;
  final String levelTitle;
  final String levelSubtitle;
  final String emptyLevelMessage;
  final String emptyClassMessage;
  final String Function(PaymentLevel level)? levelItemSubtitle;
  final String Function(PaymentClass classModel)? classItemSubtitle;

  const PaymentLevelClassSelectionSheet({
    super.key,
    required this.levels,
    required this.classesForLevel,
    required this.onClassSelected,
    required this.levelTitle,
    required this.levelSubtitle,
    this.emptyLevelMessage = 'No levels available',
    this.emptyClassMessage = 'No classes available for this level',
    this.levelItemSubtitle,
    this.classItemSubtitle,
  });

  @override
  State<PaymentLevelClassSelectionSheet> createState() =>
      _PaymentLevelClassSelectionSheetState();
}

class _PaymentLevelClassSelectionSheetState
    extends State<PaymentLevelClassSelectionSheet> {
  PaymentLevel? _selectedLevel;
  int _pageIndex = 0;
  int _previousPageIndex = 0;

  void _selectLevel(PaymentLevel level) {
    setState(() {
      _previousPageIndex = _pageIndex;
      _pageIndex = 1;
      _selectedLevel = level;
    });
  }

  void _goBackToLevels() {
    setState(() {
      _previousPageIndex = _pageIndex;
      _pageIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedLevel = _selectedLevel;
    final classes = selectedLevel == null
        ? const <PaymentClass>[]
        : widget.classesForLevel(selectedLevel.id);
    final isForward = _pageIndex > _previousPageIndex;

    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9E1EE),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final begin =
                    isForward ? const Offset(1, 0) : const Offset(-1, 0);
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: begin,
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: _pageIndex == 0
                  ? _PaymentSelectionPage<PaymentLevel>(
                      key: const ValueKey('levels'),
                      title: widget.levelTitle,
                      subtitle: widget.levelSubtitle,
                      items: widget.levels,
                      emptyMessage: widget.emptyLevelMessage,
                      itemTitle: (level) => level.levelName,
                      itemSubtitle: (level) =>
                          widget.levelItemSubtitle?.call(level) ??
                          '${widget.classesForLevel(level.id).length} classes',
                      icon: Icons.school_outlined,
                      onSelected: _selectLevel,
                    )
                  : _PaymentSelectionPage<PaymentClass>(
                      key: ValueKey('classes-${selectedLevel?.id}'),
                      title: 'Select class',
                      subtitle: selectedLevel?.levelName ?? '',
                      leading: IconButton(
                        tooltip: 'Back to levels',
                        onPressed: _goBackToLevels,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                      items: classes,
                      emptyMessage: widget.emptyClassMessage,
                      itemTitle: (classModel) => classModel.className,
                      itemSubtitle: (classModel) =>
                          widget.classItemSubtitle?.call(classModel) ??
                          'Class payments',
                      icon: Icons.class_outlined,
                      onSelected: (classModel) {
                        final level = _selectedLevel;
                        if (level == null) return;
                        widget.onClassSelected(level, classModel);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentSelectionPage<T> extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? leading;
  final List<T> items;
  final String emptyMessage;
  final String Function(T item) itemTitle;
  final String Function(T item) itemSubtitle;
  final IconData icon;
  final ValueChanged<T> onSelected;

  const _PaymentSelectionPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    required this.items,
    required this.emptyMessage,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.icon,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.64,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (leading != null) ...[
                SizedBox(width: 40, height: 40, child: leading),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.normal700(
                        fontSize: 20,
                        color: AppColors.backgroundDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.normal400(
                        fontSize: 13,
                        color: AppColors.text10Light,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      emptyMessage,
                      style: AppTextStyles.normal500(
                        fontSize: 14,
                        color: AppColors.text10Light,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return InkWell(
                        onTap: () => onSelected(item),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F9FC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5EAF3)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.eLearningBtnColor1
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  icon,
                                  color: AppColors.eLearningBtnColor1,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      itemTitle(item),
                                      style: AppTextStyles.normal600(
                                        fontSize: 15,
                                        color: AppColors.backgroundDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      itemSubtitle(item),
                                      style: AppTextStyles.normal400(
                                        fontSize: 12,
                                        color: AppColors.text10Light,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.text10Light,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
