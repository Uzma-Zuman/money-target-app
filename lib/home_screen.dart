import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_target/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MoneyTargetApp());
}

class MoneyTargetApp extends StatefulWidget {
  const MoneyTargetApp({super.key});

  @override
  State<MoneyTargetApp> createState() => _MoneyTargetAppState();
}

class _MoneyTargetAppState extends State<MoneyTargetApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? false;
    setState(() => _themeMode = isDark ? ThemeMode.dark : ThemeMode.light);
  }

  void _toggleTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDark);
    setState(() => _themeMode = isDark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Money Target Tracker',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: DashboardScreen(onThemeChange: _toggleTheme),
    );
  }
}

class IncomeEntry {
  final double amount;
  final String currency;
  final DateTime timestamp;
  final String period;

  IncomeEntry({
    required this.amount,
    required this.currency,
    required this.timestamp,
    required this.period,
  });

  Map<String, dynamic> toMap() => {
    'amount': amount,
    'currency': currency,
    'timestamp': timestamp.toIso8601String(),
    'period': period,
  };

  static IncomeEntry fromMap(Map<String, dynamic> m) => IncomeEntry(
    amount: (m['amount'] as num).toDouble(),
    currency: m['currency'] as String,
    timestamp: DateTime.parse(m['timestamp'] as String),
    period: m['period'] as String,
  );
}

class DashboardScreen extends StatefulWidget {
  final Function(bool) onThemeChange;
  const DashboardScreen({super.key, required this.onThemeChange});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<String> periods = ['Monthly', 'Weekly', 'Yearly'];
  String selectedPeriod = 'Monthly';

  Map<String, double> totalTargets = {
    'Monthly': 2500000,
    'Weekly': 625000,
    'Yearly': 30000000,
  };

  Map<String, double> collected = {
    'Monthly': 0,
    'Weekly': 0,
    'Yearly': 0,
  };

  String currency = 'PKR';
  List<IncomeEntry> history = [];

  final currencyFormatter = NumberFormat.currency(symbol: '', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();

    final tStr = prefs.getString('totalTargets');
    if (tStr != null) {
      final parsed = Map<String, dynamic>.from(jsonDecode(tStr));
      totalTargets = parsed.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    final cStr = prefs.getString('collected');
    if (cStr != null) {
      final parsed = Map<String, dynamic>.from(jsonDecode(cStr));
      collected = parsed.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    currency = prefs.getString('currency') ?? 'PKR';

    final histStr = prefs.getString('history');
    if (histStr != null) {
      final list = jsonDecode(histStr) as List<dynamic>;
      history = list.map((e) => IncomeEntry.fromMap(Map<String, dynamic>.from(e))).toList();
    }

    setState(() {});
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('totalTargets', jsonEncode(totalTargets));
    await prefs.setString('collected', jsonEncode(collected));
    await prefs.setString('currency', currency);
    await prefs.setString('history', jsonEncode(history.map((e) => e.toMap()).toList()));
  }

  void _addIncome(double amount, {String? period}) {
    final p = period ?? selectedPeriod;
    setState(() {
      collected[p] = (collected[p] ?? 0) + amount;
      history.insert(
        0,
        IncomeEntry(
          amount: amount,
          currency: currency,
          timestamp: DateTime.now(),
          period: p,
        ),
      );
    });
    _saveAll();
  }

  Future<void> _resetAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
            'This will reset all targets, collected amounts, and income history to zero. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        totalTargets = {'Monthly': 0, 'Weekly': 0, 'Yearly': 0};
        collected = {'Monthly': 0, 'Weekly': 0, 'Yearly': 0};
        history.clear();
      });
      await _saveAll();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('All data has been reset to zero.')));
    }
  }

  void _openAddIncomeSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // remove transparency to fix paint delay
      backgroundColor: Theme.of(context).cardColor,
      builder: (ctx) => AddIncomeSheet(
        initialCurrency: currency,
        periods: periods,
        onAdd: (amount, chosenPeriod) {
          _addIncome(amount, period: chosenPeriod);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SettingsScreen(
        initialCurrency: currency,
        initialTargets: totalTargets,
        onSave: (newCurrency, newTargets, isDark) {
          setState(() {
            currency = newCurrency;
            totalTargets = Map.from(newTargets);
          });
          widget.onThemeChange(isDark);
          _saveAll();
        },
      ),
    ));
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final t = totalTargets[selectedPeriod] ?? 1.0;
    final c = collected[selectedPeriod] ?? 0.0;
    final remaining = (t - c).clamp(0.0, double.infinity);
    final progress = (c / (t == 0 ? 1 : t)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title:
        const Text('Money Target Tracker', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined, color: Colors.redAccent),
            tooltip: 'Reset All',
            onPressed: _resetAllData,
          ),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              _headerCard(context, t, c, remaining, progress),
              _periodSelector(),
              const SizedBox(height: 14),
              _infoCardsRow(context, t, c),
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Income History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              _historyList(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddIncomeSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Income'),
      ),
    );
  }

  Widget _headerCard(BuildContext context, double t, double c, double remaining, double progress) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [Colors.teal.shade800, Colors.teal.shade600]
              : [Colors.teal.shade600, Colors.teal.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 10,
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDark ? Colors.white : Colors.white,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${(progress * 100).toStringAsFixed(1)}%",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedPeriod,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Target',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.white.withOpacity(0.9),
                    )),
                const SizedBox(height: 6),
                Text(
                  '$currency ${NumberFormat.currency(symbol: '', decimalDigits: 2).format(t)}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _tinyStat('Collected', c, Colors.greenAccent.shade400, isDark),
                    const SizedBox(width: 12),
                    _tinyStat('Remaining', remaining, Colors.redAccent.shade200, isDark),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: periods.map((p) {
          final isSelected = p == selectedPeriod;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => selectedPeriod = p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.teal : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    p.substring(0, 1),
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _infoCardsRow(BuildContext context, double t, double c) {
    return Row(
      children: [
        Expanded(
            child: _thinInfoCard('Target',
                '$currency ${NumberFormat.currency(symbol: '', decimalDigits: 2).format(t)}',
                context)),
        const SizedBox(width: 10),
        Expanded(
            child: _thinInfoCard(
                'Collected',
                '$currency ${NumberFormat.currency(symbol: '', decimalDigits: 2).format(c)}',
                context,
                color: Colors.green)),
      ],
    );
  }

  Widget _historyList() {
    final filtered = history.where((h) => h.period == selectedPeriod).toList();

    if (filtered.isEmpty) {
      return Expanded(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.hourglass_empty, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text('No entries yet', style: TextStyle(color: Colors.grey.shade600)),
          ]),
        ),
      );
    }

    return Expanded(
      child: ListView.separated(
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, idx) => IncomeTile(entry: filtered[idx], currencySymbol: currency),
      ),
    );
  }

  Widget _tinyStat(String label, double value, Color color, bool isDark) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.white70,
                  fontSize: 12,
                )),
            const SizedBox(height: 2),
            Text(
              NumberFormat.currency(symbol: '', decimalDigits: 0).format(value),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        )
      ],
    );
  }


  Widget _thinInfoCard(String title, String value, BuildContext context, {Color? color}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTextColor = isDark ? Colors.white : Colors.black87;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color ?? baseTextColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
  }

class AddIncomeSheet extends StatefulWidget {
  final Function(double amount, String period) onAdd;
  final String initialCurrency;
  final List<String> periods;

  const AddIncomeSheet({
    super.key,
    required this.onAdd,
    required this.initialCurrency,
    required this.periods,
  });

  @override
  State<AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends State<AddIncomeSheet> {
  final TextEditingController _controller = TextEditingController();
  String selectedPeriod = 'Monthly';
  String? currency;
  bool includeNow = true;

  @override
  void initState() {
    super.initState();

    // ✅ Assign immediately
    currency = widget.initialCurrency;
    selectedPeriod = widget.periods.isNotEmpty ? widget.periods.first : 'Monthly';

    // ✅ Trigger rebuild one frame later to ensure currency paints correctly
    Future.microtask(() {
      if (mounted) setState(() {});
    });
  }

  void _submit() {
    final text = _controller.text.replaceAll(',', '').trim();
    final amount = double.tryParse(text);
    if (amount == null || amount <= 0) return;
    widget.onAdd(amount, selectedPeriod);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottomInset),
      duration: const Duration(milliseconds: 250),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add Income',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _controller.text = '5000';
                    },
                    child: const Text('Preset'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ✅ Currency label + field row
              Row(
                children: [
                  AnimatedOpacity(
                    opacity: currency == null ? 0 : 1,
                    duration: const Duration(milliseconds: 150),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        currency ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        hintText: 'Enter amount',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedPeriod,
                      items: widget.periods
                          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                          .toList(),
                      onChanged: (v) => setState(() => selectedPeriod = v ?? selectedPeriod),
                      decoration: InputDecoration(
                        border:
                        OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: const Text('Add'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: includeNow,
                    onChanged: (v) => setState(() => includeNow = v ?? true),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text('Apply to current period only'),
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

class IncomeTile extends StatelessWidget {
  final IncomeEntry entry;
  final String currencySymbol;
  const IncomeTile({super.key, required this.entry, required this.currencySymbol});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: '', decimalDigits: 2);
    final time = DateFormat('dd MMM yyyy • hh:mm a').format(entry.timestamp);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.green.shade50,
            child: Icon(Icons.trending_up, color: Colors.green.shade700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$currencySymbol ${fmt.format(entry.amount)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(time,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ]),
          ),
          Container(
            padding:
            const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8)),
            child: Text(entry.period,
                style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
          )
        ],
      ),
    );
  }
}
