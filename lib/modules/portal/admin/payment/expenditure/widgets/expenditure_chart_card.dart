import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_empty_state.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class ExpenditureChartCard extends StatelessWidget {
  final List<PaymentChartPoint> chartData;
  final String reportType;
  final String? groupBy;

  const ExpenditureChartCard({
    super.key,
    required this.chartData,
    required this.reportType,
    required this.groupBy,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedGroupBy = groupBy?.toLowerCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expense trend',
                  style: AppTextStyles.normal700(
                    fontSize: 16,
                    color: AppColors.backgroundDark,
                  ),
                ),
              ),
              Text(
                _chartLabel(reportType, normalizedGroupBy),
                style: AppTextStyles.normal500(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (chartData.isEmpty)
            const ExpenditureEmptyState(
              icon: Icons.bar_chart_rounded,
              title: 'No chart data',
              message: 'Expense activity for this filter will show here.',
            )
          else
            SizedBox(
              height: 300,
              child: normalizedGroupBy == null || normalizedGroupBy == 'date'
                  ? _ExpenditureLineChart(chartData: chartData)
                  : _ExpenditureBarChart(chartData: chartData),
            ),
        ],
      ),
    );
  }

  String _chartLabel(String reportType, String? groupBy) {
    final period = reportType.capitalize();
    if (groupBy == null || groupBy.isEmpty) return period;
    return '$period by ${groupBy.capitalize()}';
  }
}

class _ExpenditureBarChart extends StatelessWidget {
  final List<PaymentChartPoint> chartData;

  const _ExpenditureBarChart({required this.chartData});

  @override
  Widget build(BuildContext context) {
    final maxY = _maxY(chartData);

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        minY: 0,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: const Color(0xFFE8EDF5),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= chartData.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _shortLabel(chartData[index].x),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.normal500(
                      fontSize: 10,
                      color: AppColors.text10Light,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (int i = 0; i < chartData.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: chartData[i].y,
                  width: 18,
                  borderRadius: BorderRadius.circular(6),
                  color: const Color(0xFFDC2626),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: const Color(0xFFF1F5F9),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ExpenditureLineChart extends StatelessWidget {
  final List<PaymentChartPoint> chartData;

  const _ExpenditureLineChart({required this.chartData});

  @override
  Widget build(BuildContext context) {
    final labels = chartData.map((point) => point.x).toList();
    final maxY = _maxY(chartData);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (chartData.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: const Color(0xFFE8EDF5),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= labels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _shortLabel(labels[index]),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.normal500(
                      fontSize: 10,
                      color: AppColors.text10Light,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (int i = 0; i < chartData.length; i++)
                FlSpot(i.toDouble(), chartData[i].y),
            ],
            isCurved: true,
            color: const Color(0xFFDC2626),
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFFDC2626).withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

double _maxY(List<PaymentChartPoint> chartData) {
  final maxValue = chartData.fold<double>(
    0,
    (max, point) => point.y > max ? point.y : max,
  );
  if (maxValue <= 0) return 1;
  return maxValue * 1.2;
}

String _shortLabel(String value) {
  final parsedDate = DateTime.tryParse(value);
  if (parsedDate != null) {
    return DateFormat('MMM yy').format(parsedDate);
  }
  if (value.length <= 10) return value;
  return value.substring(0, 10);
}

extension _StringCapitalize on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }
}
