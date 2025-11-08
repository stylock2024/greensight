import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Locale/timezone untuk paparan tarikh MY
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

// Chart
import 'package:fl_chart/fl_chart.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _storeKey = 'harvest_entries_v1';

  // ===== Harvest top 3 =====
  List<_HarvestEntry> _latest3 = [];

  // ===== Locale / TZ =====
  bool _intlReady = false;
  bool _tzReady = false;
  late tz.Location _myLoc;

  // ===== Realtime chart state =====
  Timer? _timer;
  bool _live = true;

  // Masa mula siri data untuk paksi-X (dummy time)
  late DateTime _seriesStartUtc;

  // x-axis = index saat (0..n), simpan last 60 points
  static const int _maxPoints = 60;
  int _tick = 0;
  final List<FlSpot> _tempSpots = <FlSpot>[];
  final List<FlSpot> _humSpots = <FlSpot>[];

  @override
  void initState() {
    super.initState();
    _bootstrap().then((_) => _loadLatest());
    _seedInitialChart();
    _startLiveFeed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ===== Setup =====
  Future<void> _bootstrap() async {
    if (!_tzReady) {
      tzdata.initializeTimeZones();
      _myLoc = tz.getLocation('Asia/Kuala_Lumpur');
      _tzReady = true;
    }
    if (!_intlReady) {
      await initializeDateFormatting('ms_MY', null);
      _intlReady = true;
    }
  }

  // ===== Harvest helpers =====
  String _fmtMYT(DateTime dt) {
    if (!_tzReady || !_intlReady) {
      return DateFormat('dd/MM/yyyy HH:mm').format(dt.toLocal());
    }
    final utc = dt.isUtc ? dt : dt.toUtc();
    final myt = tz.TZDateTime.from(utc, _myLoc);
    final df = DateFormat('dd/MM/yyyy HH:mm', 'ms_MY');
    return df.format(myt);
  }

  // Label tarikh semasa (MYT) untuk chip di tajuk
  String _todayDateLabel() {
    final nowUtc = DateTime.now().toUtc();
    if (!_tzReady || !_intlReady) {
      return DateFormat('dd MMM yyyy').format(nowUtc.toLocal());
    }
    final myt = tz.TZDateTime.from(nowUtc, _myLoc);
    return DateFormat('dd MMM yyyy', 'ms_MY').format(myt);
  }

  // Format masa untuk axis X (HH:mm:ss) berasaskan _seriesStartUtc + seconds
  String _fmtTickToClock(double v) {
    final secs = v.floor();
    final base = _seriesStartUtc.add(Duration(seconds: secs)); // UTC → MYT
    if (!_tzReady || !_intlReady) {
      return DateFormat('HH:mm:ss').format(base.toLocal());
    }
    final myt = tz.TZDateTime.from(base, _myLoc);
    return DateFormat('HH:mm:ss', 'ms_MY').format(myt);
  }

  Future<void> _loadLatest() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storeKey) ?? [];
    final items = raw
        .map((e) => _HarvestEntry.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() {
      _latest3 = items.take(3).toList();
    });
  }

  // ===== Realtime chart (mock feed; ganti dengan data IoT nanti) =====
  void _seedInitialChart() {
    // Mulakan siri 19s di belakang supaya graf tak kosong
    _seriesStartUtc = DateTime.now().toUtc().subtract(const Duration(seconds: 19));
    _tick = 0;
    _tempSpots.clear();
    _humSpots.clear();
    for (int i = 0; i < 20; i++) {
      _appendPoint(mock: true);
    }
  }

  void _startLiveFeed() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_live) return;
      _appendPoint(mock: true);
    });
  }

  // Di sini kau boleh ganti dengan bacaan sebenar (MQTT/HTTP/Firestore)
  void _appendPoint({bool mock = false, double? temp, double? hum}) {
    _tick++; // 1 tick = 1 saat
    double nextTemp;
    double nextHum;

    if (mock) {
      // simple wave + noise
      nextTemp = 27.0 +
          1.2 * (0.5 * (1 + (math.sin(_tick / 8.0)))) +
          _rand(-0.2, 0.2);
      nextHum = 65.0 +
          3.0 * (0.5 * (1 + (math.sin(_tick / 12.0 + 0.7)))) +
          _rand(-0.8, 0.8);
    } else {
      nextTemp = temp ?? 27.0;
      nextHum = hum ?? 65.0;
    }

    // X = seconds since _seriesStartUtc
    final x = _tick.toDouble();
    _tempSpots.add(FlSpot(x, nextTemp));
    _humSpots.add(FlSpot(x, nextHum));

    if (_tempSpots.length > _maxPoints) _tempSpots.removeAt(0);
    if (_humSpots.length > _maxPoints) _humSpots.removeAt(0);

    if (mounted) setState(() {});
  }

  double _rand(double min, double max) {
    // Very small LCG pseudo-random
    _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
    final r01 = _seed / 0x7fffffff;
    return min + (max - min) * r01;
  }

  int _seed = 123456789;

  @override
  Widget build(BuildContext context) {
    final green = Colors.green;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.green[700],
        title: const Text('GreenSight'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/');
            },
            icon: const Icon(Icons.start, color: Colors.black),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadLatest,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Hero / Overview =====
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade700, Colors.green.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome 👋',
                      style: TextStyle(
                        color: Colors.green[50],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Smart Agro Monitoring',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _heroPill(
                          icon: Icons.sensors,
                          label: 'Sensors',
                          value: '4 online',
                        ),
                        const SizedBox(width: 10),
                        _heroPill(
                          icon: Icons.toggle_off_outlined,
                          label: 'Actuators',
                          value: '3 active',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ===== Environmental Monitoring Trend + current date =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Text(
                      'Environmental Monitoring Trend',
                      style: TextStyle(
                        color: Colors.grey[900],
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Text(
                        _todayDateLabel(), // 👈 Tarikh semasa MYT
                        style: TextStyle(
                          color: Colors.green[900],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Kalau nak hidupkan balik realtime toggle, buka block ni:
                    // Row(
                    //   children: [
                    //     Text(
                    //       'Realtime',
                    //       style: TextStyle(color: Colors.grey[800], fontSize: 12),
                    //     ),
                    //     Switch(
                    //       value: _live,
                    //       onChanged: (v) => setState(() => _live = v),
                    //       materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    //       activeColor: Colors.white,
                    //       activeTrackColor: Colors.green[700],
                    //     ),
                    //   ],
                    // ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: _EnvChart(
                  tempSpots: _tempSpots,
                  humSpots: _humSpots,
                  tickToTime: _fmtTickToClock,
                ),
              ),

              const SizedBox(height: 16),

              // ===== Recent Harvests (dynamic top 3) =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'Recent Harvests',
                  style: TextStyle(
                    color: Colors.grey[900],
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              if (_latest3.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'No recent harvests yet',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                )
              else
                ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _latest3.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final e = _latest3[i];
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.local_florist, color: Colors.green),
                        ),
                        title: Text(
                          e.type,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(_fmtMYT(e.timestamp)),
                        trailing: Text(
                          '${e.weightKg.toStringAsFixed(2)} kg',
                          style: TextStyle(color: Colors.grey[700], fontSize: 12),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  // === Small helpers ===

  Widget _heroPill({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (color ?? Colors.white).withOpacity(0.25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(color: Colors.green[50], fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// ===== Chart widget =====
class _EnvChart extends StatelessWidget {
  final List<FlSpot> tempSpots;
  final List<FlSpot> humSpots;
  final String Function(double x) tickToTime;

  const _EnvChart({
    required this.tempSpots,
    required this.humSpots,
    required this.tickToTime,
  });

  @override
  Widget build(BuildContext context) {
    final gridColor = Colors.grey.withOpacity(0.2);
    final textColor = Colors.grey[700]!;
    final card = Theme.of(context).cardColor;

    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          )
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: LineChart(
        LineChartData(
          minY: 0,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 10,
            getDrawingHorizontalLine: (v) =>
                FlLine(color: gridColor, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                reservedSize: 36,
                showTitles: true,
                interval: 10,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: textColor),
                ),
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
                reservedSize: 20,
                showTitles: true,
                interval: 10, // label setiap 10 saat
                getTitlesWidget: (v, meta) => Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    tickToTime(v),
                    style: TextStyle(fontSize: 10, color: textColor),
                  ),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border.all(color: gridColor),
          ),
          lineTouchData: LineTouchData(
            handleBuiltInTouches: true,
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              tooltipBgColor: Colors.black.withOpacity(0.65),
              getTooltipItems: (spots) => spots.map((s) {
                final label =
                    '${s.barIndex == 0 ? 'Temp' : 'Humidity'}: ${s.y.toStringAsFixed(1)}'
                    '${s.barIndex == 0 ? '°C' : '%'}\n${tickToTime(s.x)}';
                return LineTooltipItem(
                  label,
                  const TextStyle(color: Colors.white, fontSize: 11),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            // Temperature series (°C)
            LineChartBarData(
              spots: tempSpots,
              isCurved: true,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [Colors.red.withOpacity(0.25), Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              color: Colors.redAccent,
            ),
            // Humidity series (%)
            LineChartBarData(
              spots: humSpots,
              isCurved: true,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                    colors: [Colors.blue.withOpacity(0.25), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter),
              ),
              color: Colors.blueAccent,
            ),
          ],
        ),
      ),
    );
  }
}

// ====== Small model (mirror of HarvestEntry) for HomePage only ======
class _HarvestEntry {
  final String type;
  final double weightKg;
  final DateTime timestamp;

  _HarvestEntry({
    required this.type,
    required this.weightKg,
    required this.timestamp,
  });

  factory _HarvestEntry.fromJson(Map<String, dynamic> map) => _HarvestEntry(
    type: map['type'] as String,
    weightKg: (map['weightKg'] as num).toDouble(),
    timestamp: DateTime.parse(map['timestamp'] as String),
  );
}
