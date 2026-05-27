import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class ReceiptFilterSheet extends StatefulWidget {
  final Map<String, dynamic> initialParams;
  final List<PaymentLevel> levels;
  final List<PaymentClass> classes;
  final List<int> sessions;
  final ValueChanged<Map<String, dynamic>> onApply;

  const ReceiptFilterSheet({
    super.key,
    required this.initialParams,
    required this.levels,
    required this.classes,
    required this.sessions,
    required this.onApply,
  });

  @override
  State<ReceiptFilterSheet> createState() => _ReceiptFilterSheetState();
}

class _ReceiptFilterSheetState extends State<ReceiptFilterSheet> {
  late String _reportType;
  late String _customType;
  late String _groupBy;
  late DateTime _fromDate;
  late DateTime _toDate;
  late Map<String, List<int>> _selectedFilters;

  static const _quickFilters = [
    _FilterOption(label: 'Termly', value: 'termly'),
    _FilterOption(label: 'Session', value: 'session'),
    _FilterOption(label: 'Monthly', value: 'monthly'),
  ];

  static const _datePresets = [
    _FilterOption(label: 'Today', value: 'today'),
    _FilterOption(label: 'Yesterday', value: 'yesterday'),
    _FilterOption(label: 'This week', value: 'this_week'),
    _FilterOption(label: 'Last week', value: 'last_week'),
    _FilterOption(label: 'Last 30 days', value: 'last_30_days'),
    _FilterOption(label: 'This month', value: 'this_month'),
    _FilterOption(label: 'Last month', value: 'last_month'),
    _FilterOption(label: 'Custom range', value: 'range'),
  ];

  static const _groupOptions = [
    _FilterOption(label: 'Level', value: 'level'),
    _FilterOption(label: 'Class', value: 'class'),
    _FilterOption(label: 'Month', value: 'month'),
  ];

  @override
  void initState() {
    super.initState();
    _reportType = widget.initialParams['report_type']?.toString() ?? 'monthly';
    _customType =
        widget.initialParams['custom_type']?.toString() ?? 'this_month';
    _groupBy = widget.initialParams['group_by']?.toString() ?? 'level';
    _fromDate = _monthStart(
      DateTime.tryParse(widget.initialParams['start_date']?.toString() ?? '') ??
          DateTime.now(),
    );
    _toDate = _monthStart(
      DateTime.tryParse(widget.initialParams['end_date']?.toString() ?? '') ??
          DateTime.now(),
    );
    _selectedFilters = _parseFilters(widget.initialParams['filters']);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          minChildSize: 0.55,
          maxChildSize: 0.92,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF7F9FC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD7DEEA),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Filter payments',
                                style: AppTextStyles.normal700(
                                  fontSize: 20,
                                  color: AppColors.backgroundDark,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _FilterSection(
                          title: 'Quick filters',
                          child: _OptionWrap(
                            options: _quickFilters,
                            selectedValues: {_reportType},
                            onSelected: (value) {
                              setState(() {
                                _reportType = value;
                                if (value != 'custom') {
                                  _customType = 'this_month';
                                }
                              });
                            },
                          ),
                        ),
                        _FilterSection(
                          title: 'Custom date',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _OptionWrap(
                                options: _datePresets,
                                selectedValues: _reportType == 'custom'
                                    ? {_customType}
                                    : const <String>{},
                                onSelected: (value) {
                                  setState(() {
                                    _reportType = 'custom';
                                    _customType = value;
                                  });
                                },
                              ),
                              if (_reportType == 'custom' &&
                                  _customType == 'range') ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _MonthField(
                                        label: 'From month',
                                        date: _fromDate,
                                        onTap: () => _pickMonth(isStart: true),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _MonthField(
                                        label: 'To month',
                                        date: _toDate,
                                        onTap: () => _pickMonth(isStart: false),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        _FilterSection(
                          title: 'Group by',
                          child: _OptionWrap(
                            options: _groupOptions,
                            selectedValues: _groupBy.isEmpty
                                ? const <String>{}
                                : {_groupBy},
                            onSelected: (value) {
                              setState(() {
                                _groupBy = _groupBy == value ? '' : value;
                              });
                            },
                          ),
                        ),
                        _FilterSection(
                          title: 'Filter by',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.sessions.isNotEmpty)
                                _FilterSelectorRow(
                                  title: 'Session / Term',
                                  value: _sessionTermSummary,
                                  hasSelection: _selectedSession != null ||
                                      _selectedTerm != null,
                                  onTap: _showSessionTermSheet,
                                  onClear: _clearSessionTerm,
                                ),
                              _FilterSelectorRow(
                                title: 'Level',
                                value: _multiSelectSummary(
                                  key: 'levels',
                                  allLabel: 'All levels',
                                  items: widget.levels
                                      .map(
                                        (level) => _FilterOption(
                                          label: level.levelName,
                                          value: level.id.toString(),
                                        ),
                                      )
                                      .toList(),
                                ),
                                hasSelection:
                                    _selectedFilters['levels']?.isNotEmpty ==
                                        true,
                                onTap: () => _showMultiSelectSheet(
                                  title: 'Select levels',
                                  filterKey: 'levels',
                                  items: widget.levels
                                      .map(
                                        (level) => _FilterOption(
                                          label: level.levelName,
                                          value: level.id.toString(),
                                        ),
                                      )
                                      .toList(),
                                ),
                                onClear: () => _clearFilter('levels'),
                              ),
                              _FilterSelectorRow(
                                title: 'Class',
                                value: _multiSelectSummary(
                                  key: 'classes',
                                  allLabel: 'All classes',
                                  items: widget.classes
                                      .map(
                                        (classModel) => _FilterOption(
                                          label: classModel.className,
                                          value: classModel.id.toString(),
                                        ),
                                      )
                                      .toList(),
                                ),
                                hasSelection:
                                    _selectedFilters['classes']?.isNotEmpty ==
                                        true,
                                onTap: () => _showMultiSelectSheet(
                                  title: 'Select classes',
                                  filterKey: 'classes',
                                  items: widget.classes
                                      .map(
                                        (classModel) => _FilterOption(
                                          label: classModel.className,
                                          value: classModel.id.toString(),
                                        ),
                                      )
                                      .toList(),
                                ),
                                onClear: () => _clearFilter('classes'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _reset,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.eLearningBtnColor1,
                              side: const BorderSide(
                                color: AppColors.eLearningBtnColor1,
                              ),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _apply,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.eLearningBtnColor1,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Apply filters'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickMonth({required bool isStart}) async {
    final currentDate = isStart ? _fromDate : _toDate;
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MonthYearPickerSheet(initialDate: currentDate),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _fromDate = _monthStart(picked);
      } else {
        _toDate = _monthStart(picked);
      }
    });
  }

  void _reset() {
    setState(() {
      _reportType = 'monthly';
      _customType = 'this_month';
      _groupBy = 'level';
      _fromDate = _monthStart(DateTime.now());
      _toDate = _monthStart(DateTime.now());
      _selectedFilters = {};
    });
  }

  void _apply() {
    if (_reportType == 'custom' &&
        _customType == 'range' &&
        _fromDate.isAfter(_toDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Start date cannot be after end date')),
      );
      return;
    }

    final params = <String, dynamic>{
      'report_type': _reportType,
    };

    if (_groupBy.isNotEmpty) {
      params['group_by'] = _groupBy;
    }

    if (_reportType == 'custom') {
      params['custom_type'] = _customType;
      if (_customType == 'range') {
        params['start_date'] = DateFormat('yyyy-MM-dd').format(_fromDate);
        params['end_date'] = DateFormat('yyyy-MM-dd').format(
          _monthEnd(_toDate),
        );
      }
    }

    if (_selectedFilters.isNotEmpty) {
      params['filters'] = _selectedFilters;
    }

    widget.onApply(params);
    Navigator.pop(context);
  }

  Set<String> _stringValues(String key) {
    return (_selectedFilters[key] ?? [])
        .map((value) => value.toString())
        .toSet();
  }

  void _setValues(String key, Set<String> values) {
    setState(() {
      if (values.isEmpty) {
        _selectedFilters.remove(key);
      } else {
        _selectedFilters[key] =
            values.map((value) => int.tryParse(value) ?? 0).toList();
      }
    });
  }

  int? get _selectedSession => _selectedFilters['sessions']?.firstOrNull;

  int? get _selectedTerm => _selectedFilters['terms']?.firstOrNull;

  void _clearFilter(String key) {
    setState(() => _selectedFilters.remove(key));
  }

  void _clearSessionTerm() {
    setState(() {
      _selectedFilters.remove('sessions');
      _selectedFilters.remove('terms');
    });
  }

  String get _sessionTermSummary {
    final session = _selectedSession == null
        ? 'Any session'
        : '${_selectedSession! - 1}/$_selectedSession';
    final term =
        _selectedTerm == null ? 'Any term' : _termLabel(_selectedTerm!);
    return '$session • $term';
  }

  String _multiSelectSummary({
    required String key,
    required String allLabel,
    required List<_FilterOption> items,
  }) {
    final selectedValues = _selectedFilters[key] ?? [];
    if (selectedValues.isEmpty) return allLabel;
    if (selectedValues.length == 1) {
      final value = selectedValues.first.toString();
      return items
          .firstWhere(
            (item) => item.value == value,
            orElse: () => _FilterOption(label: allLabel, value: ''),
          )
          .label;
    }
    return '${selectedValues.length} selected';
  }

  Future<void> _showSessionTermSheet() async {
    final result = await showModalBottomSheet<_SessionTermSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SessionTermPickerSheet(
        sessions: widget.sessions,
        initialSession: _selectedSession,
        initialTerm: _selectedTerm,
      ),
    );

    if (result == null) return;
    setState(() {
      _selectedFilters['sessions'] = [result.session];
      _selectedFilters['terms'] = [result.term];
    });
  }

  Future<void> _showMultiSelectSheet({
    required String title,
    required String filterKey,
    required List<_FilterOption> items,
  }) async {
    final selectedValues = _stringValues(filterKey);
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MultiSelectFilterSheet(
        title: title,
        items: items,
        selectedValues: selectedValues,
      ),
    );

    if (result == null) return;
    _setValues(filterKey, result);
  }

  Map<String, List<int>> _parseFilters(dynamic value) {
    if (value is! Map) return {};
    return value.map(
      (key, value) => MapEntry(
        key.toString(),
        value is List
            ? value.map((item) => int.tryParse(item.toString()) ?? 0).toList()
            : <int>[],
      ),
    );
  }

  DateTime _monthStart(DateTime date) => DateTime(date.year, date.month);

  DateTime _monthEnd(DateTime date) => DateTime(date.year, date.month + 1, 0);
}

class _FilterSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _FilterSection({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.normal700(
              fontSize: 14,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _FilterSelectorRow extends StatelessWidget {
  final String title;
  final String value;
  final bool hasSelection;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _FilterSelectorRow({
    required this.title,
    required this.value,
    required this.hasSelection,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.normal500(
                          fontSize: 11,
                          color: AppColors.text10Light,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal600(
                          fontSize: 13,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasSelection)
                  IconButton(
                    onPressed: onClear,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.text10Light,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.text10Light,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionWrap extends StatelessWidget {
  final List<_FilterOption> options;
  final Set<String> selectedValues;
  final ValueChanged<String>? onSelected;

  const _OptionWrap({
    required this.options,
    required this.selectedValues,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = selectedValues.contains(option.value);
        return ChoiceChip(
          label: Text(option.label),
          selected: isSelected,
          showCheckmark: false,
          labelStyle: AppTextStyles.normal600(
            fontSize: 12,
            color: isSelected ? Colors.white : AppColors.eLearningBtnColor1,
          ),
          selectedColor: AppColors.eLearningBtnColor1,
          backgroundColor: const Color(0xFFEFF4FF),
          side: BorderSide(
            color: isSelected
                ? AppColors.eLearningBtnColor1
                : const Color(0xFFD7E2F4),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          onSelected: (_) => onSelected?.call(option.value),
        );
      }).toList(),
    );
  }
}

class _MonthField extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _MonthField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.normal500(
                  fontSize: 11,
                  color: AppColors.text10Light,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('MMM yyyy').format(date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.normal600(
                        fontSize: 13,
                        color: AppColors.backgroundDark,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: AppColors.eLearningBtnColor1,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  final DateTime initialDate;

  const _MonthYearPickerSheet({required this.initialDate});

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  late int _selectedMonth;
  late int _selectedYear;
  late final FixedExtentScrollController _monthController;
  late final FixedExtentScrollController _yearController;
  late final List<int> _years;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.initialDate.month;
    _selectedYear = widget.initialDate.year;
    final currentYear = DateTime.now().year;
    _years = [for (int year = currentYear + 1; year >= 2000; year--) year];
    _monthController = FixedExtentScrollController(
      initialItem: _selectedMonth - 1,
    );
    _yearController = FixedExtentScrollController(
      initialItem: _years.indexOf(_selectedYear).clamp(0, _years.length - 1),
    );
  }

  @override
  void dispose() {
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7DEEA),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Select month',
              style: AppTextStyles.normal700(
                fontSize: 18,
                color: AppColors.backgroundDark,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 178,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Divider(height: 1, color: Color(0xFFE8EDF5)),
                      SizedBox(height: 42),
                      Divider(height: 1, color: Color(0xFFE8EDF5)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 104,
                        child: _WheelPicker(
                          controller: _monthController,
                          itemCount: _months.length,
                          labelBuilder: (index) => _months[index],
                          onSelectedItemChanged: (index) {
                            setState(() => _selectedMonth = index + 1);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 104,
                        child: _WheelPicker(
                          controller: _yearController,
                          itemCount: _years.length,
                          labelBuilder: (index) => _years[index].toString(),
                          onSelectedItemChanged: (index) {
                            setState(() => _selectedYear = _years[index]);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                DateFormat('MMMM yyyy').format(
                  DateTime(_selectedYear, _selectedMonth),
                ),
                style: AppTextStyles.normal600(
                  fontSize: 13,
                  color: AppColors.text10Light,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  DateTime(_selectedYear, _selectedMonth),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.eLearningBtnColor1,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Use month'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelPicker extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int itemCount;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelectedItemChanged;

  const _WheelPicker({
    required this.controller,
    required this.itemCount,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 42,
      perspective: 0.003,
      diameterRatio: 1.35,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onSelectedItemChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: itemCount,
        builder: (context, index) {
          return Center(
            child: Text(
              labelBuilder(index),
              style: AppTextStyles.normal700(
                fontSize: 16,
                color: AppColors.backgroundDark,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SessionTermPickerSheet extends StatefulWidget {
  final List<int> sessions;
  final int? initialSession;
  final int? initialTerm;

  const _SessionTermPickerSheet({
    required this.sessions,
    required this.initialSession,
    required this.initialTerm,
  });

  @override
  State<_SessionTermPickerSheet> createState() =>
      _SessionTermPickerSheetState();
}

class _SessionTermPickerSheetState extends State<_SessionTermPickerSheet> {
  late int _selectedSession;
  late int _selectedTerm;
  late FixedExtentScrollController _sessionController;
  late FixedExtentScrollController _termController;

  static const _terms = [
    _TermOption(label: 'First term', value: 1),
    _TermOption(label: 'Second term', value: 2),
    _TermOption(label: 'Third term', value: 3),
  ];

  @override
  void initState() {
    super.initState();
    _selectedSession = widget.initialSession ?? widget.sessions.first;
    _selectedTerm = widget.initialTerm ?? _terms.first.value;
    final sessionIndex = widget.sessions.indexOf(_selectedSession);
    _sessionController = FixedExtentScrollController(
      initialItem: sessionIndex < 0 ? 0 : sessionIndex,
    );
    _termController = FixedExtentScrollController(
      initialItem: (_selectedTerm - 1).clamp(0, _terms.length - 1),
    );
  }

  @override
  void dispose() {
    _sessionController.dispose();
    _termController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7DEEA),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Select session and term',
              style: AppTextStyles.normal700(
                fontSize: 18,
                color: AppColors.backgroundDark,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 178,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Divider(height: 1, color: Color(0xFFE8EDF5)),
                      SizedBox(height: 42),
                      Divider(height: 1, color: Color(0xFFE8EDF5)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 118,
                        child: _WheelPicker(
                          controller: _sessionController,
                          itemCount: widget.sessions.length,
                          labelBuilder: (index) {
                            final year = widget.sessions[index];
                            return '${year - 1}/$year';
                          },
                          onSelectedItemChanged: (index) {
                            setState(() {
                              _selectedSession = widget.sessions[index];
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 118,
                        child: _WheelPicker(
                          controller: _termController,
                          itemCount: _terms.length,
                          labelBuilder: (index) => _terms[index].label,
                          onSelectedItemChanged: (index) {
                            setState(() {
                              _selectedTerm = _terms[index].value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '${_selectedSession - 1}/$_selectedSession • ${_termLabel(_selectedTerm)}',
                style: AppTextStyles.normal600(
                  fontSize: 13,
                  color: AppColors.text10Light,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  _SessionTermSelection(
                    session: _selectedSession,
                    term: _selectedTerm,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.eLearningBtnColor1,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Use selection'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MultiSelectFilterSheet extends StatefulWidget {
  final String title;
  final List<_FilterOption> items;
  final Set<String> selectedValues;

  const _MultiSelectFilterSheet({
    required this.title,
    required this.items,
    required this.selectedValues,
  });

  @override
  State<_MultiSelectFilterSheet> createState() =>
      _MultiSelectFilterSheetState();
}

class _MultiSelectFilterSheetState extends State<_MultiSelectFilterSheet> {
  late Set<String> _selectedValues;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedValues = Set<String>.from(widget.selectedValues);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = widget.items
        .where(
          (item) => item.label.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD7DEEA),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              style: AppTextStyles.normal700(
                                fontSize: 18,
                                color: AppColors.backgroundDark,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() => _selectedValues = {});
                            },
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE8EDF5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE8EDF5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: visibleItems.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = visibleItems[index];
                      final isSelected = _selectedValues.contains(item.value);
                      return CheckboxListTile(
                        value: isSelected,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.trailing,
                        activeColor: AppColors.eLearningBtnColor1,
                        title: Text(
                          item.label,
                          style: AppTextStyles.normal600(
                            fontSize: 14,
                            color: AppColors.backgroundDark,
                          ),
                        ),
                        onChanged: (_) {
                          setState(() {
                            if (isSelected) {
                              _selectedValues.remove(item.value);
                            } else {
                              _selectedValues.add(item.value);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, _selectedValues),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.eLearningBtnColor1,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Apply ${_selectedValues.length} selected'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SessionTermSelection {
  final int session;
  final int term;

  const _SessionTermSelection({
    required this.session,
    required this.term,
  });
}

String _termLabel(int term) {
  switch (term) {
    case 1:
      return 'First term';
    case 2:
      return 'Second term';
    case 3:
      return 'Third term';
    default:
      return 'Term $term';
  }
}

class _TermOption {
  final String label;
  final int value;

  const _TermOption({
    required this.label,
    required this.value,
  });
}

class _FilterOption {
  final String label;
  final String value;

  const _FilterOption({
    required this.label,
    required this.value,
  });
}
