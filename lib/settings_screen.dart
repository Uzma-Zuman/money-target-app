import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:currency_picker/currency_picker.dart';

class SettingsScreen extends StatefulWidget {
  final String initialCurrency;
  final Map<String, double> initialTargets;
  final Function(String newCurrency, Map<String, double> targets, bool isDark) onSave;

  const SettingsScreen({
    super.key,
    required this.initialCurrency,
    required this.initialTargets,
    required this.onSave,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Currency selectedCurrency;
  late Map<String, TextEditingController> controllers;
  bool isDark = false;

  @override
  void initState() {
    super.initState();
    // Default currency object based on initial code
    selectedCurrency = CurrencyService().findByCode(widget.initialCurrency) ??
        CurrencyService().findByCode('USD')!;
    controllers = {
      for (final k in widget.initialTargets.keys)
        k: TextEditingController(text: widget.initialTargets[k]!.toStringAsFixed(0))
    };
    _loadThemeFlag();
  }

  Future<void> _loadThemeFlag() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getBool('isDarkMode') ?? false;
    setState(() => isDark = t);
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final Map<String, double> newTargets = {};
    controllers.forEach((k, ctr) {
      final val = double.tryParse(ctr.text.replaceAll(',', '')) ?? 0;
      newTargets[k] = val;
    });

    widget.onSave(selectedCurrency.code, newTargets, isDark);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', selectedCurrency.code);
    await prefs.setString('totalTargets', jsonEncode(newTargets));
    await prefs.setBool('isDarkMode', isDark);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved successfully 🎉')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDarkMode
                ? [Colors.teal.shade900, Colors.black]
                : [Colors.teal.shade100, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _glassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader('💱 Currency'),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () {
                          showCurrencyPicker(
                            context: context,
                            showFlag: true,
                            showCurrencyName: true,
                            showCurrencyCode: true,
                            onSelect: (Currency curr) {
                              setState(() => selectedCurrency = curr);
                            },
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Text(
                                selectedCurrency.flag ?? '🌍',
                                style: const TextStyle(fontSize: 24),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${selectedCurrency.code}  (${selectedCurrency.symbol ?? ''})',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.arrow_drop_down, color: Colors.teal, size: 28),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                _glassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader('🎯 Savings Targets'),
                      const SizedBox(height: 10),
                      for (final p in widget.initialTargets.keys)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: controllers[p],
                            keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            decoration: InputDecoration(
                              labelText: '$p Target',
                              prefixIcon: Padding(
                                padding: const EdgeInsets.only(left: 14, right: 8),
                                child: Text(
                                  selectedCurrency.symbol ?? '',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal,
                                  ),
                                ),
                              ),
                              prefixIconConstraints:
                              const BoxConstraints(minWidth: 0, minHeight: 0),
                              labelStyle:
                              const TextStyle(fontWeight: FontWeight.w600),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.15),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(color: Colors.teal.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                BorderSide(color: Colors.teal.shade700, width: 2),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                _glassCard(
                  child: SwitchListTile(
                    title: const Text(
                      'Dark Mode',
                      style:
                      TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    secondary: Icon(
                      isDark
                          ? Icons.nightlight_round
                          : Icons.wb_sunny_outlined,
                      color: Colors.teal,
                    ),
                    value: isDark,
                    onChanged: (v) => setState(() => isDark = v),
                    activeColor: Colors.teal,
                  ),
                ),

                const SizedBox(height: 30),

                // Save Button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.teal.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save_rounded, size: 22),
                    label: const Text(
                      'Save Settings',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _saveSettings,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Colors.teal.shade800,
      ),
    );
  }
}
