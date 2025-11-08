// harvest.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

// Calendar
import 'package:table_calendar/table_calendar.dart';

class HarvestPage extends StatefulWidget {
  const HarvestPage({super.key});

  @override
  State<HarvestPage> createState() => _HarvestPageState();
}

class _HarvestPageState extends State<HarvestPage> {
  // ===== Storage keys =====
  static const _storeKey = 'harvest_entries_v1';
  static const _planKey  = 'harvest_plans_v1';

  // ===== Harvest entries =====
  final List<HarvestEntry> _entries = [];

  // ===== Planned activities (calendar) =====
  final List<PlanEntry> _plans = [];
  late DateTime _focusedDay;
  DateTime? _selectedDay;

  // === Locale & Timezone flags ===
  bool _intlReady = false;
  bool _tzReady = false;
  late tz.Location _myLoc;

  @override
  void initState() {
    super.initState();
    _bootstrap(); // init intl + timezone
    _focusedDay = DateTime.now();
    _selectedDay = _stripToDate(DateTime.now());
    _loadEntries();
    _loadPlans();
  }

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
    if (mounted) setState(() {});
  }

  // ======= Persistence =======
  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storeKey) ?? [];
    final items = raw
        .map((e) => HarvestEntry.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
    setState(() {
      _entries
        ..clear()
        ..addAll(items);
    });
  }

  Future<void> _saveEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _entries.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_storeKey, raw);
  }

  Future<void> _loadPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_planKey) ?? [];
    final items = raw
        .map((e) => PlanEntry.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
    setState(() {
      _plans
        ..clear()
        ..addAll(items);
    });
  }

  Future<void> _savePlans() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _plans.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_planKey, raw);
  }

  // ======= Date helpers =======
  DateTime _stripToDate(DateTime dt) {
    final local = DateTime(dt.year, dt.month, dt.day);
    return local;
  }

  String _fmtMYT(DateTime dt) {
    if (!_tzReady || !_intlReady) {
      return DateFormat('dd/MM/yyyy HH:mm').format(dt.toLocal());
    }
    final utc = dt.isUtc ? dt : dt.toUtc();
    final myt = tz.TZDateTime.from(utc, _myLoc);
    return DateFormat('dd/MM/yyyy HH:mm', 'ms_MY').format(myt);
  }

  String _fmtMYDateOnly(DateTime dtLocal) {
    if (!_intlReady) {
      return DateFormat('dd MMM yyyy').format(dtLocal);
    }
    return DateFormat('dd MMM yyyy', 'ms_MY').format(dtLocal);
  }

  // Dapatkan (tahun, bulan) ikut MYT
  (int year, int month) _yearMonthMYT(DateTime utc) {
    if (!_tzReady) {
      final l = utc.toLocal();
      return (l.year, l.month);
    }
    final myt = tz.TZDateTime.from(utc.isUtc ? utc : utc.toUtc(), _myLoc);
    return (myt.year, myt.month);
  }

  // ======= Harvest dialogs =======
  Future<void> _showAddDialog() async {
    final formKey = GlobalKey<FormState>();
    String? selectedType;
    final weightCtrl = TextEditingController();

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Add A New Data',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: StatefulBuilder(
              builder: (context, setDialogState) {
                return ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0)
                      .chain(CurveTween(curve: Curves.easeOutBack))
                      .animate(anim1),
                  child: FadeTransition(
                    opacity: anim1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420, minWidth: 320),
                      child: AlertDialog(
                        scrollable: true,
                        backgroundColor: Colors.green[100],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text(
                          'Add New Data',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        content: Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(ctx).viewInsets.bottom,
                          ),
                          child: Form(
                            key: formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    value: selectedType,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      labelText: 'Type of Harvest',
                                      prefixIcon: Icon(Icons.local_florist),
                                      border: OutlineInputBorder(),
                                    ),
                                    items: const [
                                      DropdownMenuItem(value: 'Terung', child: Text('Terung')),
                                      DropdownMenuItem(value: 'Bendi', child: Text('Bendi')),
                                      DropdownMenuItem(value: 'Cili', child: Text('Cili')),
                                    ],
                                    onChanged: (v) => setDialogState(() => selectedType = v),
                                    validator: (v) =>
                                    (v == null || v.isEmpty) ? 'Select harvest type' : null,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: weightCtrl,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Weight (kg)',
                                    hintText: 'Eg: 2.4',
                                    prefixIcon: Icon(Icons.scale),
                                    border: OutlineInputBorder(),
                                  ),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Insert harvest weight';
                                    }
                                    final val = double.tryParse(v);
                                    if (val == null) return 'Insert a valid number';
                                    if (val <= 0) return 'Must be > 0';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel', style: TextStyle(color: Colors.black87)),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                final entry = HarvestEntry(
                                  type: selectedType!,
                                  weightKg: double.parse(weightCtrl.text.trim()),
                                  timestamp: DateTime.now().toUtc(),
                                );
                                setState(() => _entries.insert(0, entry));
                                _saveEntries();
                                Navigator.of(ctx).pop();
                              }
                            },
                            child: const Text('OK', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      transitionBuilder: (context, anim, _, child) {
        return FadeTransition(opacity: anim, child: child);
      },
    );
  }

  Future<void> _showEditDialog(HarvestEntry entry, int index) async {
    final formKey = GlobalKey<FormState>();
    final weightCtrl = TextEditingController(text: entry.weightKg.toStringAsFixed(2));

    final List<String> baseTypes = ['Terung', 'Bendi', 'Cili'];
    final List<String> typeOptions = List<String>.from(baseTypes);
    if (!typeOptions.contains(entry.type)) typeOptions.insert(0, entry.type);

    String? selectedType = entry.type;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Edit Rekod',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: StatefulBuilder(
              builder: (context, setDialogState) {
                return ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0)
                      .chain(CurveTween(curve: Curves.easeOutBack))
                      .animate(anim1),
                  child: FadeTransition(
                    opacity: anim1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420, minWidth: 320),
                      child: AlertDialog(
                        scrollable: true,
                        backgroundColor: Colors.green[100],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: const Text(
                          'Edit Data',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        content: Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(ctx).viewInsets.bottom,
                          ),
                          child: Form(
                            key: formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    value: selectedType,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      labelText: 'Type of Harvest',
                                      prefixIcon: Icon(Icons.local_florist),
                                      border: OutlineInputBorder(),
                                    ),
                                    items: typeOptions
                                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                        .toList(),
                                    onChanged: (v) => setDialogState(() => selectedType = v),
                                    validator: (v) =>
                                    (v == null || v.isEmpty) ? 'Select Harvest Type' : null,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: weightCtrl,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Weight (kg)',
                                    prefixIcon: Icon(Icons.scale),
                                    border: OutlineInputBorder(),
                                  ),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Compulsary';
                                    final val = double.tryParse(v);
                                    if (val == null) return 'Insert a valid number';
                                    if (val <= 0) return 'Number must be > 0';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Cancel', style: TextStyle(color: Colors.black87)),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green[700],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                final updated = HarvestEntry(
                                  type: selectedType!,
                                  weightKg: double.parse(weightCtrl.text.trim()),
                                  timestamp: entry.timestamp,
                                );
                                setState(() => _entries[index] = updated);
                                _saveEntries();
                                Navigator.of(ctx).pop();
                              }
                            },
                            child: const Text('Save', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      transitionBuilder: (context, anim, _, child) {
        return FadeTransition(opacity: anim, child: child);
      },
    );
  }

  // ======= Plan dialog =======
  Future<void> _showAddPlanDialog(DateTime initialDay) async {
    final formKey = GlobalKey<FormState>();
    String? selectedType;
    final noteCtrl = TextEditingController();

    DateTime day = _stripToDate(initialDay);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          scrollable: true,
          backgroundColor: Colors.green[50],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Add Planned Activity'),
          content: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      readOnly: true,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: 'Date',
                        prefixIcon: const Icon(Icons.event),
                        border: const OutlineInputBorder(),
                        hintText: _fmtMYDateOnly(day),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: selectedType,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Type',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Harvest', child: Text('Harvest')),
                          DropdownMenuItem(value: 'Delivery', child: Text('Delivery')),
                          DropdownMenuItem(
                            value: 'Maintenance/Inspection',
                            child: Text('Maintenance/Inspection'),
                          ),
                        ],
                        onChanged: (v) => selectedType = v,
                        validator: (v) => (v == null || v.isEmpty) ? 'Select a type' : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: noteCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Notes',
                        hintText: 'e.g. Harvest Plot A / Deliver to Client X',
                        prefixIcon: Icon(Icons.note_alt_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.black87)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final plan = PlanEntry(
                    dateUtc: DateTime.utc(day.year, day.month, day.day),
                    type: selectedType!,
                    note: noteCtrl.text.trim(),
                    createdAtUtc: DateTime.now().toUtc(),
                  );
                  setState(() => _plans.add(plan));
                  _savePlans();
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // ======= Monthly Stats (NEW) =======

  Future<void> _pickMonthAndShowStats() async {
    // Guna showDatePicker untuk pilih bulan (hari abaikan)
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year, now.month, 1),
      firstDate: DateTime(2020, 1),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Select a month',
      fieldLabelText: 'Month',
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(
              primary: Colors.green[700],
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    await _showMonthlyStatsDialog(picked.year, picked.month);
  }

  Future<void> _showMonthlyStatsDialog(int year, int month) async {
    // tapis ikut bulan MYT
    final filtered = _entries.where((e) {
      final (y, m) = _yearMonthMYT(e.timestamp);
      return y == year && m == month;
    }).toList();

    // kiraan
    final totalCount = filtered.length;
    final totalKg = filtered.fold<double>(0.0, (sum, e) => sum + e.weightKg);

    // pecahan jenis
    final Map<String, _TypeAgg> byType = {};
    for (final e in filtered) {
      byType.putIfAbsent(e.type, () => _TypeAgg());
      byType[e.type]!.count += 1;
      byType[e.type]!.kg += e.weightKg;
    }

    // format tajuk bulan
    String monthTitle;
    if (_intlReady) {
      final df = DateFormat('MMMM yyyy', 'ms_MY');
      monthTitle = df.format(DateTime(year, month, 1));
    } else {
      monthTitle = DateFormat('MMMM yyyy').format(DateTime(year, month, 1));
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.green[50],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Harvest Stats — $monthTitle'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _statRow('Total Records', totalCount.toString()),
                  const SizedBox(height: 6),
                  _statRow('Total Weight (kg)', totalKg.toStringAsFixed(2)),
                  const Divider(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'By Type',
                      style: TextStyle(
                        color: Colors.grey[900],
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (byType.isEmpty)
                    Text('No data for this month', style: TextStyle(color: Colors.grey[700]))
                  else
                    ...byType.entries.map((e) {
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.local_florist, color: Colors.green),
                        title: Text(
                          e.key,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          '${e.value.count}x • ${e.value.kg.toStringAsFixed(2)} kg',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close', style: TextStyle(color: Colors.black87)),
            ),
          ],
        );
      },
    );
  }

  Widget _statRow(String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  // ======= UI =======
  double get _totalKg => _entries.fold(0.0, (sum, e) => sum + (e.weightKg));

  List<PlanEntry> get _plansForSelected {
    if (_selectedDay == null) return const [];
    final keyUtc = DateTime.utc(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
    return _plans
        .where((p) =>
    p.dateUtc.year == keyUtc.year &&
        p.dateUtc.month == keyUtc.month &&
        p.dateUtc.day == keyUtc.day)
        .toList()
      ..sort((a, b) => a.type.compareTo(b.type));
  }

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
      body: ListView(
        children: [
          // ===== Hero / Header =====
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
                Text('Harvesting Record',
                    style: TextStyle(
                        color: Colors.green[50],
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _pill(
                      icon: Icons.shopping_basket_outlined,
                      label: 'Entries',
                      value: _entries.length.toString(),
                    ),
                    const SizedBox(width: 10),
                    _pill(
                      icon: Icons.monitor_weight_outlined,
                      label: 'Total (kg)',
                      value: _totalKg.toStringAsFixed(2),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ===== List header + Monthly stats action =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Text(
                  'List of Harvest',
                  style: TextStyle(
                    color: Colors.grey[900],
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Monthly Stats',
                  onPressed: _pickMonthAndShowStats,
                  icon: const Icon(Icons.insights_outlined, color: Colors.green),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // ===== Harvest list =====
          if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24),
              child: Center(
                child: Text(
                  'No record.\nClick “Add Harvest” button to add data',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ),
            )
          else
            ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, i) {
                final e = _entries[i];
                return Slidable(
                  key: ValueKey('${e.type}-${e.timestamp.toIso8601String()}-$i'),
                  endActionPane: ActionPane(
                    motion: const DrawerMotion(),
                    extentRatio: 0.44,
                    children: [
                      SlidableAction(
                        onPressed: (_) => _showEditDialog(e, i),
                        backgroundColor: Colors.blue[600]!,
                        foregroundColor: Colors.white,
                        icon: Icons.edit,
                        label: 'Edit',
                        borderRadius: BorderRadius.circular(12),
                      ),
                      SlidableAction(
                        onPressed: (_) {
                          setState(() => _entries.removeAt(i));
                          _saveEntries();
                        },
                        backgroundColor: Colors.red[500]!,
                        foregroundColor: Colors.white,
                        icon: Icons.delete,
                        label: 'Delete',
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ],
                  ),
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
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
                        style: TextStyle(
                          color: Colors.grey[900],
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => _showEditDialog(e, i),
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 18),

          // ===== Calendar: Planned Activities =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Text(
                  'Planned Activities (Calendar)',
                  style: TextStyle(
                    color: Colors.grey[900],
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Add plan for selected date',
                  onPressed: () => _showAddPlanDialog(_selectedDay ?? DateTime.now()),
                  icon: const Icon(Icons.add_circle, color: Colors.green),
                )
              ],
            ),
          ),
          const SizedBox(height: 6),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: _buildCalendarCard(context),
          ),

          const SizedBox(height: 8),

          // ===== List of plans for selected day =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Plans on ${_fmtMYDateOnly(_selectedDay ?? DateTime.now())}',
              style: TextStyle(
                color: Colors.grey[900],
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (_plansForSelected.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: Text(
                'No plan on this date. Tap + to add.',
                style: TextStyle(color: Colors.grey[700]),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _plansForSelected.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, i) {
                final p = _plansForSelected[i];
                final chipColor = _planColor(p.type);
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: chipColor.withOpacity(0.12),
                      child: Icon(_planIcon(p.type), color: chipColor),
                    ),
                    title: Text(p.type, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(p.note),
                    trailing: IconButton(
                      tooltip: 'Delete',
                      onPressed: () {
                        setState(() => _plans.remove(p));
                        _savePlans();
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 80), // spacing bawah
        ],
      ),

      // ===== FAB Add Harvest =====
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: green[700],
        onPressed: _showAddDialog,
        label: const Text('Add Harvest', style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // ===== Calendar Card =====
  Widget _buildCalendarCard(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: TableCalendar<PlanEntry>(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2035, 12, 31),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selected, focused) {
            setState(() {
              _selectedDay = _stripToDate(selected);
              _focusedDay = focused;
            });
          },
          onPageChanged: (focused) => _focusedDay = focused,
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.monday,
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: Colors.green.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            selectedDecoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          eventLoader: (day) {
            final keyUtc = DateTime.utc(day.year, day.month, day.day);
            return _plans
                .where((p) =>
            p.dateUtc.year == keyUtc.year &&
                p.dateUtc.month == keyUtc.month &&
                p.dateUtc.day == keyUtc.day)
                .toList();
          },
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, day, events) {
              if (events.isEmpty) return const SizedBox.shrink();
              return Positioned(
                bottom: 2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    events.length.clamp(1, 3),
                        (i) {
                      final e = events[i] as PlanEntry;
                      final c = _planColor(e.type);
                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ===== UI helpers =====
  Widget _pill({
    required IconData icon,
    required String label,
    required String value,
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
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.data_exploration, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: Colors.green[50], fontSize: 12)),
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

  Color _planColor(String type) {
    switch (type) {
      case 'Harvest':
        return Colors.green;
      case 'Delivery':
        return Colors.blue;
      case 'Maintenance/Inspection':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _planIcon(String type) {
    switch (type) {
      case 'Harvest':
        return Icons.agriculture;
      case 'Delivery':
        return Icons.local_shipping_outlined;
      case 'Maintenance/Inspection':
        return Icons.build_circle_outlined;
      default:
        return Icons.event_note;
    }
  }
}

// ===== Models =====
class HarvestEntry {
  final String type;
  final double weightKg;
  final DateTime timestamp;

  HarvestEntry({
    required this.type,
    required this.weightKg,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'weightKg': weightKg,
    'timestamp': timestamp.toIso8601String(), // UTC → "Z"
  };

  factory HarvestEntry.fromJson(Map<String, dynamic> map) => HarvestEntry(
    type: map['type'] as String,
    weightKg: (map['weightKg'] as num).toDouble(),
    timestamp: DateTime.parse(map['timestamp'] as String),
  );
}

class PlanEntry {
  final DateTime dateUtc;     // tarikh (UTC midnight)
  final String type;          // Harvest / Delivery / Maintenance/Inspection
  final String note;          // nota ringkas
  final DateTime createdAtUtc;

  PlanEntry({
    required this.dateUtc,
    required this.type,
    required this.note,
    required this.createdAtUtc,
  });

  Map<String, dynamic> toJson() => {
    'dateUtc': dateUtc.toIso8601String(),
    'type': type,
    'note': note,
    'createdAtUtc': createdAtUtc.toIso8601String(),
  };

  factory PlanEntry.fromJson(Map<String, dynamic> map) => PlanEntry(
    dateUtc: DateTime.parse(map['dateUtc'] as String),
    type: map['type'] as String,
    note: map['note'] as String,
    createdAtUtc: DateTime.parse(map['createdAtUtc'] as String),
  );
}

// ===== helper struct for aggregation =====
class _TypeAgg {
  int count = 0;
  double kg = 0.0;
}
