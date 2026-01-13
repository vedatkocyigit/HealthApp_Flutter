import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../db/database.dart';
import 'package:health_app/models/enums/MetricType.dart';
import 'package:health_app/models/enums/TimeRange.dart';


class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  TimeRange selectedRange = TimeRange.week;
  MetricType selectedMetric = MetricType.hydration;

  List<_ChartItem> chartData = [];
  List<_ChartItem> chartData2 = [];
  bool isLoading = false;
  double totalValue = 0;
  double avgValue = 0;
  double minValue = 0;
  double maxValue = 0;

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  Future<void> loadStats() async {
    setState(() => isLoading = true);
    final db = await DatabaseHelper.getDatabase();
    chartData.clear();
    chartData2.clear();
    totalValue = 0;
    avgValue = 0;
    minValue = double.infinity;
    maxValue = 0;

    try {
      final days = selectedRange == TimeRange.week ? 7 : 30;

      switch (selectedMetric) {
        case MetricType.hydration:
          await _loadHydrationData(db, days);
          break;
        case MetricType.steps:
          await _loadStepsData(db, days);
          break;
        case MetricType.sleep:
          await _loadSleepData(db, days);
          break;
        case MetricType.stress:
          await _loadStressData(db, days);
          break;
        case MetricType.mood:
          await _loadMoodData(db, days);
          break;
        case MetricType.bloodPressure:
          await _loadBloodPressureData(db, days);
          break;
        case MetricType.bloodSugar:
          await _loadBloodSugarData(db, days);
          break;
        case MetricType.temperature:
          await _loadTemperatureData(db, days);
          break;
        case MetricType.pms:
          await _loadPmsData(db, days);
          break;
        case MetricType.period:
          await _loadPeriodData(db);
          break;
      }

      if (chartData.isNotEmpty) {
        final nonZero = chartData
            .where((e) => e.value > 0)
            .map((e) => e.value)
            .toList();
        if (nonZero.isNotEmpty) {
          totalValue = nonZero.reduce((a, b) => a + b);
          avgValue = totalValue / nonZero.length;
          minValue = nonZero.reduce((a, b) => a < b ? a : b);
          maxValue = nonZero.reduce((a, b) => a > b ? a : b);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hata: $e"),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _loadHydrationData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.rawQuery(
        'SELECT SUM(hydration) as total FROM water WHERE date = ?',
        [key],
      );
      final value = result.isNotEmpty && result.first['total'] != null
          ? (result.first['total'] as num).toDouble() / 1000
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadStepsData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.query(
        'steps',
        columns: ['steps'],
        where: 'date = ?',
        whereArgs: [key],
      );
      final value = result.isNotEmpty
          ? (result.first['steps'] as int).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadSleepData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.query(
        'sleep',
        columns: ['hours'],
        where: 'date = ?',
        whereArgs: [key],
      );
      final value = result.isNotEmpty
          ? (result.first['hours'] as num).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadStressData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.query(
        'stress_logs',
        columns: ['level'],
        where: 'date = ?',
        whereArgs: [key],
      );
      final value = result.isNotEmpty
          ? (result.first['level'] as int).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadMoodData(dynamic db, int days) async {
    final moodMap = {
      'Mutlu': 5,
      'Huzurlu': 4,
      'Normal': 3,
      'Yorgun': 2,
      'Endişeli': 2,
      'Sinirli': 1,
      'Üzgün': 1,
    };
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.query(
        'mood',
        columns: ['mood'],
        where: 'date = ?',
        whereArgs: [key],
      );
      double value = 0;
      if (result.isNotEmpty) {
        final mood = result.first['mood'] as String?;
        value = (moodMap[mood] ?? 3).toDouble();
      }
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadBloodPressureData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final start = DateTime(date.year, date.month, date.day).toIso8601String();
      final end = DateTime(
        date.year,
        date.month,
        date.day,
        23,
        59,
        59,
      ).toIso8601String();

      final result = await db.rawQuery(
        'SELECT AVG(systolic) as sys, AVG(diastolic) as dia FROM blood_pressure WHERE date >= ? AND date <= ?',
        [start, end],
      );

      double sys = 0, dia = 0;
      if (result.isNotEmpty && result.first['sys'] != null) {
        sys = (result.first['sys'] as num).toDouble();
        dia = (result.first['dia'] as num).toDouble();
      }

      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: sys,
          date: date,
        ),
      );
      chartData2.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: dia,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadBloodSugarData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final start = DateTime(date.year, date.month, date.day).toIso8601String();
      final end = DateTime(
        date.year,
        date.month,
        date.day,
        23,
        59,
        59,
      ).toIso8601String();

      final result = await db.rawQuery(
        'SELECT AVG(value) as avg FROM blood_sugar WHERE date >= ? AND date <= ?',
        [start, end],
      );

      final value = result.isNotEmpty && result.first['avg'] != null
          ? (result.first['avg'] as num).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadTemperatureData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final start = DateTime(date.year, date.month, date.day).toIso8601String();
      final end = DateTime(
        date.year,
        date.month,
        date.day,
        23,
        59,
        59,
      ).toIso8601String();

      final result = await db.rawQuery(
        'SELECT AVG(value) as avg FROM body_temperature WHERE date >= ? AND date <= ?',
        [start, end],
      );

      final value = result.isNotEmpty && result.first['avg'] != null
          ? (result.first['avg'] as num).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadPmsData(dynamic db, int days) async {
    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final key = DateFormat("yyyy-MM-dd").format(date);
      final result = await db.query(
        'pms_journal',
        columns: ['severity'],
        where: 'date = ?',
        whereArgs: [key],
      );
      final value = result.isNotEmpty
          ? (result.first['severity'] as int).toDouble()
          : 0.0;
      chartData.add(
        _ChartItem(
          label: DateFormat("d/M").format(date),
          value: value,
          date: date,
        ),
      );
    }
  }

  Future<void> _loadPeriodData(dynamic db) async {
    final result = await db.query(
      'periods',
      orderBy: 'cycleMonth DESC',
      limit: 6,
    );
    for (final row in result.reversed) {
      final startDate = DateTime.parse(row['startDate'] as String);
      chartData.add(
        _ChartItem(
          label: _getTurkishMonth(startDate.month),
          value: (row['periodLength'] as int).toDouble(),
          date: startDate,
        ),
      );
    }
  }

  String _getTurkishMonth(int month) {
    const months = [
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F5),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: _getColor(),
                        strokeWidth: 3,
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        _buildMetricSelector(),
                        const SizedBox(height: 16),
                        if (selectedMetric != MetricType.period)
                          _buildTimeSelector(),
                        if (selectedMetric != MetricType.period)
                          const SizedBox(height: 20),
                        _buildSummaryCards(),
                        const SizedBox(height: 20),
                        _buildChartCard(),
                        if (selectedMetric == MetricType.bloodPressure) ...[
                          const SizedBox(height: 16),
                          _buildLegend(),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Sağlık Verileri",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                "İstatistikler",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_getColor(), _getColor().withOpacity(0.7)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _getColor().withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(_getIcon(), color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: MetricType.values.map((m) {
            final sel = selectedMetric == m;
            return GestureDetector(
              onTap: () {
                setState(() => selectedMetric = m);
                loadStats();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: sel ? _getColorFor(m) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text(_getEmoji(m), style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      _getName(m),
                      style: TextStyle(
                        color: sel ? Colors.white : Colors.grey.shade700,
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: TimeRange.values.map((r) {
          final sel = selectedRange == r;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => selectedRange = r);
                loadStats();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: sel
                      ? _getColor().withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  r == TimeRange.week ? "Bu Hafta" : "Bu Ay",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sel ? _getColor() : Colors.grey.shade600,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final showMinMax = [
      MetricType.bloodPressure,
      MetricType.bloodSugar,
      MetricType.temperature,
    ].contains(selectedMetric);

    if (showMinMax) {
      return Row(
        children: [
          Expanded(
            child: _buildSummaryCard(
              "Ortalama",
              _format(avgValue),
              Icons.trending_up_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSummaryCard(
              "En Düşük",
              _format(minValue == double.infinity ? 0 : minValue),
              Icons.arrow_downward_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSummaryCard(
              "En Yüksek",
              _format(maxValue),
              Icons.arrow_upward_rounded,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            "Toplam",
            _format(totalValue),
            Icons.functions_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            "Ortalama",
            _format(avgValue),
            Icons.trending_up_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            "Kayıt",
            "${chartData.where((e) => e.value > 0).length}",
            Icons.calendar_today_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_getColor().withOpacity(0.1), _getColor().withOpacity(0.2)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getColor().withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _getColor(), size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _getColor().withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_getIcon(), color: _getColor(), size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getTitle(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                  Text(
                    _getSubtitle(),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          chartData.isEmpty
              ? SizedBox(
                  height: 200,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.insert_chart_outlined_rounded,
                          size: 48,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Henüz veri yok",
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                )
              : AspectRatio(
                  aspectRatio: 1.4,
                  child: selectedMetric == MetricType.bloodPressure
                      ? _buildLineChart(dual: true)
                      : selectedMetric == MetricType.temperature
                      ? _buildLineChart(dual: false)
                      : _buildBarChart(),
                ),
        ],
      ),
    );
  }

  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        maxY: _getMaxY(),
        barGroups: List.generate(chartData.length, (i) {
          final today =
              chartData[i].date != null &&
              DateFormat("yyyy-MM-dd").format(chartData[i].date!) ==
                  DateFormat("yyyy-MM-dd").format(DateTime.now());
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: chartData[i].value,
                width: selectedRange == TimeRange.week ? 28 : 10,
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: today
                      ? [_getColor(), _getColor().withOpacity(0.8)]
                      : [
                          _getColor().withOpacity(0.6),
                          _getColor().withOpacity(0.4),
                        ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ],
          );
        }),
        titlesData: _titles(),
        gridData: _grid(),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: _getColor(),
            tooltipRoundedRadius: 12,
            getTooltipItem: (g, _, r, __) => BarTooltipItem(
              '${chartData[g.x].label}\n${_format(r.toY)}',
              const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLineChart({required bool dual}) {
    final minY = selectedMetric == MetricType.temperature ? 35.0 : 40.0;
    final maxY = selectedMetric == MetricType.temperature ? 40.0 : 180.0;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: chartData
                .asMap()
                .entries
                .where((e) => e.value.value > 0)
                .map((e) => FlSpot(e.key.toDouble(), e.value.value))
                .toList(),
            isCurved: true,
            color: dual ? const Color(0xFFE53935) : _getColor(),
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: dual
                ? null
                : BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        _getColor().withOpacity(0.3),
                        _getColor().withOpacity(0.05),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
          ),
          if (dual)
            LineChartBarData(
              spots: chartData2
                  .asMap()
                  .entries
                  .where((e) => e.value.value > 0)
                  .map((e) => FlSpot(e.key.toDouble(), e.value.value))
                  .toList(),
              isCurved: true,
              color: const Color(0xFF1E88E5),
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
        ],
        titlesData: _titles(),
        gridData: _grid(),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipBgColor: const Color(0xFF2D2D2D),
            tooltipRoundedRadius: 12,
            getTooltipItems: (spots) => spots.map((s) {
              if (dual) {
                final isSys = s.barIndex == 0;
                return LineTooltipItem(
                  '${isSys ? "Sis" : "Dia"}: ${s.y.toInt()}',
                  TextStyle(
                    color: isSys
                        ? const Color(0xFFE53935)
                        : const Color(0xFF1E88E5),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                );
              }
              return LineTooltipItem(
                '${chartData[s.x.toInt()].label}\n${s.y.toStringAsFixed(1)}°C',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  FlTitlesData _titles() {
    return FlTitlesData(
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          getTitlesWidget: (v, _) => Text(
            v.toInt().toString(),
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
        ),
      ),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (v, _) {
            final i = v.toInt();
            if (i < 0 || i >= chartData.length) return const SizedBox.shrink();
            if (selectedRange == TimeRange.month &&
                i % 5 != 0 &&
                i != chartData.length - 1)
              return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                chartData[i].label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  FlGridData _grid() {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: (_getMaxY() / 4).clamp(1, double.infinity),
      getDrawingHorizontalLine: (_) => FlLine(
        color: Colors.grey.shade200,
        strokeWidth: 1,
        dashArray: [5, 5],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _legendItem("Sistolik", const Color(0xFFE53935)),
          const SizedBox(width: 24),
          _legendItem("Diastolik", const Color(0xFF1E88E5)),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _format(double v) {
    switch (selectedMetric) {
      case MetricType.hydration:
        return "${v.toStringAsFixed(1)} L";
      case MetricType.steps:
        return v >= 1000
            ? "${(v / 1000).toStringAsFixed(1)}K"
            : v.toInt().toString();
      case MetricType.sleep:
        return "${v.toStringAsFixed(1)} sa";
      case MetricType.stress:
      case MetricType.mood:
      case MetricType.pms:
        return v.toStringAsFixed(1);
      case MetricType.bloodPressure:
        return v.toInt().toString();
      case MetricType.bloodSugar:
        return "${v.toInt()} mg/dL";
      case MetricType.temperature:
        return "${v.toStringAsFixed(1)}°C";
      case MetricType.period:
        return "${v.toInt()} gün";
    }
  }

  Color _getColor() => _getColorFor(selectedMetric);

  Color _getColorFor(MetricType m) {
    switch (m) {
      case MetricType.hydration:
        return const Color(0xFF1E88E5);
      case MetricType.steps:
        return const Color(0xFF43A047);
      case MetricType.sleep:
        return const Color(0xFF5E35B1);
      case MetricType.stress:
        return const Color(0xFFFF5722);
      case MetricType.mood:
        return const Color(0xFFFF9800);
      case MetricType.bloodPressure:
        return const Color(0xFFE53935);
      case MetricType.bloodSugar:
        return const Color(0xFFFF9800);
      case MetricType.temperature:
        return const Color(0xFFFF5722);
      case MetricType.pms:
        return const Color(0xFFEC407A);
      case MetricType.period:
        return const Color(0xFFE53935);
    }
  }

  IconData _getIcon() {
    switch (selectedMetric) {
      case MetricType.hydration:
        return Icons.water_drop_rounded;
      case MetricType.steps:
        return Icons.directions_walk_rounded;
      case MetricType.sleep:
        return Icons.bedtime_rounded;
      case MetricType.stress:
        return Icons.psychology_rounded;
      case MetricType.mood:
        return Icons.mood_rounded;
      case MetricType.bloodPressure:
        return Icons.favorite_rounded;
      case MetricType.bloodSugar:
        return Icons.bloodtype_rounded;
      case MetricType.temperature:
        return Icons.thermostat_rounded;
      case MetricType.pms:
        return Icons.book_rounded;
      case MetricType.period:
        return Icons.water_drop_rounded;
    }
  }

  String _getEmoji(MetricType m) {
    switch (m) {
      case MetricType.hydration:
        return "💧";
      case MetricType.steps:
        return "👟";
      case MetricType.sleep:
        return "😴";
      case MetricType.stress:
        return "😰";
      case MetricType.mood:
        return "😊";
      case MetricType.bloodPressure:
        return "❤️";
      case MetricType.bloodSugar:
        return "🩸";
      case MetricType.temperature:
        return "🌡️";
      case MetricType.pms:
        return "📊";
      case MetricType.period:
        return "🔴";
    }
  }

  String _getName(MetricType m) {
    switch (m) {
      case MetricType.hydration:
        return "Su";
      case MetricType.steps:
        return "Adım";
      case MetricType.sleep:
        return "Uyku";
      case MetricType.stress:
        return "Stres";
      case MetricType.mood:
        return "Ruh Hali";
      case MetricType.bloodPressure:
        return "Tansiyon";
      case MetricType.bloodSugar:
        return "Şeker";
      case MetricType.temperature:
        return "Ateş";
      case MetricType.pms:
        return "PMS";
      case MetricType.period:
        return "Regl";
    }
  }

  String _getTitle() {
    switch (selectedMetric) {
      case MetricType.hydration:
        return "Su Tüketimi";
      case MetricType.steps:
        return "Adım Sayısı";
      case MetricType.sleep:
        return "Uyku Süresi";
      case MetricType.stress:
        return "Stres Seviyesi";
      case MetricType.mood:
        return "Ruh Hali";
      case MetricType.bloodPressure:
        return "Tansiyon";
      case MetricType.bloodSugar:
        return "Kan Şekeri";
      case MetricType.temperature:
        return "Vücut Sıcaklığı";
      case MetricType.pms:
        return "PMS Şiddeti";
      case MetricType.period:
        return "Regl Süresi";
    }
  }

  String _getSubtitle() {
    switch (selectedMetric) {
      case MetricType.hydration:
        return "Günlük litre";
      case MetricType.steps:
        return "Günlük adım";
      case MetricType.sleep:
        return "Günlük saat";
      case MetricType.stress:
        return "0-10 arası";
      case MetricType.mood:
        return "1-5 arası";
      case MetricType.bloodPressure:
        return "Sistolik / Diastolik";
      case MetricType.bloodSugar:
        return "mg/dL";
      case MetricType.temperature:
        return "°C";
      case MetricType.pms:
        return "1-5 arası";
      case MetricType.period:
        return "Son 6 ay";
    }
  }

  double _getMaxY() {
    if (chartData.isEmpty) return 10;
    switch (selectedMetric) {
      case MetricType.stress:
        return 10;
      case MetricType.mood:
      case MetricType.pms:
        return 5;
      case MetricType.period:
        return 10;
      case MetricType.hydration:
        return 4;
      case MetricType.sleep:
        return 12;
      case MetricType.bloodPressure:
        return 180;
      case MetricType.bloodSugar:
        final max = chartData
            .map((e) => e.value)
            .where((v) => v > 0)
            .fold(100.0, (a, b) => a > b ? a : b);
        return (max * 1.2).ceilToDouble().clamp(150, 300);
      case MetricType.temperature:
        return 40;
      case MetricType.steps:
        final max = chartData
            .map((e) => e.value)
            .fold(0.0, (a, b) => a > b ? a : b);
        return (max * 1.2).ceilToDouble().clamp(1000, double.infinity);
    }
  }
}

class _ChartItem {
  final String label;
  final double value;
  final DateTime? date;
  _ChartItem({required this.label, required this.value, this.date});
}
