import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/receipt_empty_state.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

const _receivedChartColor = Color(0xFF16A34A);
const _receivedChartDarkColor = Color(0xFF14532D);

class ReceiptChartCard extends StatelessWidget {
  final List<PaymentChartPoint> chartData;
  final String reportType;
  final String? groupBy;

  const ReceiptChartCard({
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
                  'Payment trend',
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
            const ReceiptEmptyState(
              icon: Icons.bar_chart_rounded,
              title: 'No chart data',
              message: 'Payment activity for this filter will show here.',
            )
          else
            SizedBox(
              height: 320,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = _chartWidth(
                    chartData.length,
                    constraints.maxWidth,
                  );

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: chartWidth,
                      child: normalizedGroupBy == null ||
                              normalizedGroupBy == 'date'
                          ? _ReceiptLineChart(chartData: chartData)
                          : _ReceiptBarChart(chartData: chartData),
                    ),
                  );
                },
              ),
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

class _ReceiptBarChart extends StatelessWidget {
  final List<PaymentChartPoint> chartData;

  const _ReceiptBarChart({required this.chartData});

  @override
  Widget build(BuildContext context) {
    final maxY = _maxY(chartData);
    final yInterval = _yInterval(maxY);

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
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => _receivedChartDarkColor,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            tooltipRoundedRadius: 8,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              if (groupIndex < 0 || groupIndex >= chartData.length) {
                return null;
              }
              return BarTooltipItem(
                '${_shortLabel(chartData[groupIndex].x)}\n'
                '${formatPaymentAmount(rod.toY)}',
                AppTextStyles.normal600(
                  fontSize: 12,
                  color: Colors.white,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: yInterval,
              getTitlesWidget: _leftTitleWidget,
            ),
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
                  color: _receivedChartColor,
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

class _ReceiptLineChart extends StatelessWidget {
  final List<PaymentChartPoint> chartData;

  const _ReceiptLineChart({required this.chartData});

  @override
  Widget build(BuildContext context) {
    final labels = chartData.map((point) => point.x).toList();
    final maxY = _maxY(chartData);
    final yInterval = _yInterval(maxY);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: chartData.length <= 1 ? 1 : (chartData.length - 1).toDouble(),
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
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => _receivedChartDarkColor,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            tooltipRoundedRadius: 8,
            maxContentWidth: 150,
            getTooltipItems: (spots) {
              return spots.map((spot) {
                final index = spot.x.round().clamp(0, labels.length - 1);
                return LineTooltipItem(
                  '${_shortLabel(labels[index])}\n'
                  '${formatPaymentAmount(spot.y)}',
                  AppTextStyles.normal600(
                    fontSize: 12,
                    color: Colors.white,
                  ),
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: yInterval,
              getTitlesWidget: _leftTitleWidget,
            ),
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
            color: _receivedChartColor,
            barWidth: 3,
            dotData: FlDotData(
              show: chartData.length <= 12,
            ),
            belowBarData: BarAreaData(
              show: true,
              color: _receivedChartColor.withValues(alpha: 0.1),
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

double _chartWidth(int pointCount, double availableWidth) {
  if (pointCount <= 4) return availableWidth;
  return math.max(availableWidth, pointCount * 64.0);
}

double _yInterval(double maxY) {
  if (maxY <= 0) return 1;
  final rawInterval = maxY / 4;
  final exponent =
      math.pow(10, (math.log(rawInterval) / math.ln10).floor()).toDouble();
  final normalized = rawInterval / exponent;

  final niceNormalized = normalized <= 1
      ? 1
      : normalized <= 2
          ? 2
          : normalized <= 5
              ? 5
              : 10;

  return niceNormalized * exponent;
}

Widget _leftTitleWidget(double value, TitleMeta meta) {
  return SideTitleWidget(
    axisSide: meta.axisSide,
    space: 8,
    child: Text(
      _compactAmount(value),
      style: AppTextStyles.normal500(
        fontSize: 10,
        color: AppColors.text10Light,
      ),
    ),
  );
}

String _compactAmount(double value) {
  final absValue = value.abs();
  if (absValue >= 1000000) {
    return '${_trimCompactNumber(value / 1000000)}M';
  }
  if (absValue >= 1000) {
    return '${_trimCompactNumber(value / 1000)}K';
  }
  return value.toStringAsFixed(0);
}

String _trimCompactNumber(double value) {
  final rounded = value.roundToDouble();
  if ((value - rounded).abs() < 0.05) return rounded.toStringAsFixed(0);
  return value.toStringAsFixed(1);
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
