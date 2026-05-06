import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';

Future<DateTime?> showDobPickerBottomSheet(
  BuildContext context, {
  DateTime? initial,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  final now = DateTime.now();
  final first = firstDate ?? DateTime(1950, 1, 1);
  final last = lastDate ?? now;
  final init = (initial != null && initial.isAfter(first) && initial.isBefore(last))
      ? initial
      : DateTime(now.year - 16, now.month, now.day);

  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DobPickerSheet(initial: init, firstDate: first, lastDate: last),
  );
}

class _DobPickerSheet extends StatefulWidget {
  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;

  const _DobPickerSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<_DobPickerSheet> createState() => _DobPickerSheetState();
}

class _DobPickerSheetState extends State<_DobPickerSheet> {
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  late int _day;
  late int _month;
  late int _year;

  late final List<int> _years;
  late final FixedExtentScrollController _dayCtrl;
  late final FixedExtentScrollController _monthCtrl;
  late final FixedExtentScrollController _yearCtrl;

  @override
  void initState() {
    super.initState();
    _day = widget.initial.day;
    _month = widget.initial.month;
    _year = widget.initial.year;

    _years = List.generate(
      widget.lastDate.year - widget.firstDate.year + 1,
      (i) => widget.lastDate.year - i,
    );

    final yearIdx = _years.indexOf(_year);
    _dayCtrl = FixedExtentScrollController(initialItem: _day - 1);
    _monthCtrl = FixedExtentScrollController(initialItem: _month - 1);
    _yearCtrl = FixedExtentScrollController(initialItem: yearIdx < 0 ? 0 : yearIdx);
  }

  @override
  void dispose() {
    _dayCtrl.dispose();
    _monthCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final clampedDay = _day.clamp(1, daysInMonth);
    Navigator.of(context).pop(DateTime(_year, _month, clampedDay));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
            child: Row(
              children: [
                const Text(
                  'Date of Birth',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
          ),

          // Column labels
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: const [
                Expanded(child: Center(child: Text('Day', style: TextStyle(fontSize: 14, color: Colors.grey)))),
                Expanded(flex: 2, child: Center(child: Text('Month', style: TextStyle(fontSize: 14, color: Colors.grey)))),
                Expanded(child: Center(child: Text('Year', style: TextStyle(fontSize: 14, color: Colors.grey)))),
              ],
            ),
          ),

          // Picker columns
          SizedBox(
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Selection highlight bar
                Container(
                  height: 52,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Row(
                  children: [
                    // Day
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: _dayCtrl,
                        itemExtent: 52,
                        selectionOverlay: const SizedBox.shrink(),
                        onSelectedItemChanged: (i) => _day = i + 1,
                        children: List.generate(
                          31,
                          (i) => Center(
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(fontSize: 22, color: Color(0xFF1A1A1A)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Month
                    Expanded(
                      flex: 2,
                      child: CupertinoPicker(
                        scrollController: _monthCtrl,
                        itemExtent: 52,
                        selectionOverlay: const SizedBox.shrink(),
                        onSelectedItemChanged: (i) => _month = i + 1,
                        children: List.generate(
                          12,
                          (i) => Center(
                            child: Text(
                              _monthNames[i],
                              style: const TextStyle(fontSize: 22, color: Color(0xFF1A1A1A)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Year
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: _yearCtrl,
                        itemExtent: 52,
                        selectionOverlay: const SizedBox.shrink(),
                        onSelectedItemChanged: (i) => _year = _years[i],
                        children: _years
                            .map(
                              (y) => Center(
                                child: Text(
                                  '$y',
                                  style: const TextStyle(fontSize: 22, color: Color(0xFF1A1A1A)),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Confirm button
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Confirm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
