// lib/screens/expense_tracker_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

class FarmExpense {
  final String id;
  final String category;
  final String description;
  final double amount;
  final DateTime date;
  final bool isIncome;

  FarmExpense({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.date,
    required this.isIncome,
  });

  Map<String, dynamic> toJson() => {
        'id': id, 'category': category, 'description': description,
        'amount': amount, 'date': date.toIso8601String(), 'isIncome': isIncome,
      };
  factory FarmExpense.fromJson(Map<String, dynamic> j) => FarmExpense(
        id: j['id'], category: j['category'], description: j['description'],
        amount: (j['amount'] as num).toDouble(),
        date: DateTime.parse(j['date']), isIncome: j['isIncome'] ?? false,
      );
}

class ExpenseTrackerScreen extends StatefulWidget {
  final String languageCode;
  const ExpenseTrackerScreen({super.key, required this.languageCode});

  @override
  State<ExpenseTrackerScreen> createState() => _ExpenseTrackerScreenState();
}

class _ExpenseTrackerScreenState extends State<ExpenseTrackerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<FarmExpense> _expenses = [];
  bool _loading = true;

  bool get _isMr => widget.languageCode == 'mr';
  String _t(String en, String mr) => _isMr ? mr : en;

  static const List<Map<String, dynamic>> _expenseCategories = [
    {'key': 'seeds', 'label_en': 'Seeds', 'label_mr': 'बियाणे', 'icon': '🌱', 'color': 0xFF43A047},
    {'key': 'fertilizer', 'label_en': 'Fertilizer', 'label_mr': 'खत', 'icon': '🧪', 'color': 0xFF7B1FA2},
    {'key': 'pesticide', 'label_en': 'Pesticide', 'label_mr': 'कीटकनाशक', 'icon': '🛡️', 'color': 0xFFE53935},
    {'key': 'labor', 'label_en': 'Labor', 'label_mr': 'मजुरी', 'icon': '👷', 'color': 0xFFFF6F00},
    {'key': 'irrigation', 'label_en': 'Irrigation', 'label_mr': 'सिंचन', 'icon': '💧', 'color': 0xFF1565C0},
    {'key': 'equipment', 'label_en': 'Equipment', 'label_mr': 'उपकरणे', 'icon': '🚜', 'color': 0xFF4E342E},
    {'key': 'transport', 'label_en': 'Transport', 'label_mr': 'वाहतूक', 'icon': '🚛', 'color': 0xFF00838F},
    {'key': 'other', 'label_en': 'Other', 'label_mr': 'इतर', 'icon': '📦', 'color': 0xFF546E7A},
  ];

  static const List<Map<String, dynamic>> _incomeCategories = [
    {'key': 'crop_sale', 'label_en': 'Crop Sale', 'label_mr': 'पीक विक्री', 'icon': '🌾', 'color': 0xFF2E7D32},
    {'key': 'subsidy', 'label_en': 'Subsidy', 'label_mr': 'अनुदान', 'icon': '🏛️', 'color': 0xFF1565C0},
    {'key': 'loan', 'label_en': 'Loan', 'label_mr': 'कर्ज', 'icon': '🏦', 'color': 0xFF6A1B9A},
    {'key': 'other_income', 'label_en': 'Other', 'label_mr': 'इतर', 'icon': '💰', 'color': 0xFFF9A825},
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('farm_expenses') ?? '[]';
    setState(() {
      _expenses = (jsonDecode(raw) as List).map((e) => FarmExpense.fromJson(e)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('farm_expenses', jsonEncode(_expenses.map((e) => e.toJson()).toList()));
  }

  double get _totalIncome => _expenses.where((e) => e.isIncome).fold(0, (s, e) => s + e.amount);
  double get _totalExpense => _expenses.where((e) => !e.isIncome).fold(0, (s, e) => s + e.amount);
  double get _netBalance => _totalIncome - _totalExpense;

  List<FarmExpense> get _thisMonthExpenses {
    final now = DateTime.now();
    return _expenses.where((e) => e.date.month == now.month && e.date.year == now.year).toList();
  }

  Map<String, double> get _categoryTotals {
    final map = <String, double>{};
    for (final e in _expenses.where((e) => !e.isIncome)) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  void _addExpense(bool isIncome) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddExpenseSheet(
        isIncome: isIncome,
        languageCode: widget.languageCode,
        expenseCategories: _expenseCategories,
        incomeCategories: _incomeCategories,
        onSave: (expense) async {
          setState(() => _expenses.insert(0, expense));
          await _save();
        },
      ),
    );
  }

  void _deleteExpense(FarmExpense e) async {
    setState(() => _expenses.remove(e));
    await _save();
  }

  void _shareReport() {
    final now = DateTime.now();
    final buf = StringBuffer();
    buf.writeln('🌾 Farm Financial Report');
    buf.writeln('Generated: ${DateFormat('MMM d, yyyy').format(now)}');
    buf.writeln('');
    buf.writeln('📊 SUMMARY');
    buf.writeln('Total Income:  ₹${_totalIncome.toStringAsFixed(0)}');
    buf.writeln('Total Expense: ₹${_totalExpense.toStringAsFixed(0)}');
    buf.writeln('Net Balance:   ₹${_netBalance.toStringAsFixed(0)}');
    buf.writeln('');
    buf.writeln('📋 EXPENSES BY CATEGORY');
    _categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value))
      ..forEach((e) => buf.writeln('  ${e.key}: ₹${e.value.toStringAsFixed(0)}'));
    buf.writeln('');
    buf.writeln('📝 ALL TRANSACTIONS');
    for (final e in _expenses) {
      buf.writeln('${DateFormat('dd/MM/yy').format(e.date)} | ${e.isIncome ? '+' : '-'}₹${e.amount.toStringAsFixed(0)} | ${e.category} | ${e.description}');
    }
    Share.share(buf.toString(), subject: 'Farm Financial Report');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: Text(_t('💰 Expense Tracker', '💰 खर्च ट्रॅकर'),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _shareReport, tooltip: 'Share Report'),
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.white70),
            onPressed: _expenses.isEmpty ? null : () async {
              final ok = await showDialog<bool>(context: context,
                builder: (_) => AlertDialog(
                  title: Text(_t('Clear All?', 'सर्व हटवायचे?')),
                  content: Text(_t('This cannot be undone.', 'हे पूर्ववत करता येणार नाही.')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'रद्द करा'))),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: Text(_t('Clear', 'हटवा'), style: const TextStyle(color: Colors.red))),
                  ],
                ),
              );
              if (ok == true) { setState(() => _expenses.clear()); await _save(); }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: _t('Summary', 'सारांश')),
            Tab(text: _t('Transactions', 'व्यवहार')),
            Tab(text: _t('Analytics', 'विश्लेषण')),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : TabBarView(
              controller: _tabCtrl,
              children: [
                _buildSummaryTab(),
                _buildTransactionsTab(),
                _buildAnalyticsTab(),
              ],
            ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'income',
            onPressed: () => _addExpense(true),
            backgroundColor: Colors.green.shade700,
            child: const Icon(Icons.add, color: Colors.white),
            tooltip: 'Add Income',
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'expense',
            onPressed: () => _addExpense(false),
            backgroundColor: Colors.red.shade700,
            child: const Icon(Icons.remove, color: Colors.white),
            tooltip: 'Add Expense',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTab() {
    final balance = _netBalance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Balance card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: balance >= 0 ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)] : [const Color(0xFFB71C1C), const Color(0xFFE53935)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: (balance >= 0 ? Colors.green : Colors.red).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(children: [
            Text(_t('Net Balance', 'निव्वळ शिल्लक'),
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            Text('₹${_formatNum(balance.round())}',
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _balanceBox('📥 ${_t("Income", "उत्पन्न")}', _totalIncome, Colors.white)),
              Container(width: 1, height: 40, color: Colors.white30),
              Expanded(child: _balanceBox('📤 ${_t("Expense", "खर्च")}', _totalExpense, Colors.white)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),

        // This month
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecor(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('📅 This Month', '📅 या महिन्यात'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _miniStat(
                _t('Transactions', 'व्यवहार'),
                '${_thisMonthExpenses.length}',
                Icons.receipt_long, Colors.blue,
              )),
              const SizedBox(width: 10),
              Expanded(child: _miniStat(
                _t('Spent', 'खर्च केले'),
                '₹${_formatNum(_thisMonthExpenses.where((e) => !e.isIncome).fold(0.0, (s, e) => s + e.amount).round())}',
                Icons.trending_down, Colors.red,
              )),
              const SizedBox(width: 10),
              Expanded(child: _miniStat(
                _t('Earned', 'कमावले'),
                '₹${_formatNum(_thisMonthExpenses.where((e) => e.isIncome).fold(0.0, (s, e) => s + e.amount).round())}',
                Icons.trending_up, Colors.green,
              )),
            ]),
          ]),
        ),
        const SizedBox(height: 16),

        // Quick add buttons
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            onPressed: () => _addExpense(false),
            icon: const Icon(Icons.remove_circle_outline),
            label: Text(_t('Add Expense', 'खर्च जोडा')),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(
            onPressed: () => _addExpense(true),
            icon: const Icon(Icons.add_circle_outline),
            label: Text(_t('Add Income', 'उत्पन्न जोडा')),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )),
        ]),

        if (_expenses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(_t('Recent Transactions', 'अलीकडील व्यवहार'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ..._expenses.take(5).map((e) => _expenseRow(e)),
        ],
      ],
    );
  }

  Widget _buildTransactionsTab() {
    if (_expenses.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('📊', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 12),
        Text(_t('No transactions yet', 'अजून कोणते व्यवहार नाहीत'),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
        const SizedBox(height: 6),
        Text(_t('Tap + to add income or expense', '+ दाबा खर्च किंवा उत्पन्न जोडण्यासाठी'),
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _expenses.length,
      itemBuilder: (_, i) => _expenseRow(_expenses[i], showDelete: true),
    );
  }

  Widget _buildAnalyticsTab() {
    if (_expenses.isEmpty) {
      return Center(child: Text(_t('Add transactions to see analytics.', 'विश्लेषण पाहण्यासाठी व्यवहार जोडा.'),
          style: TextStyle(color: Colors.grey.shade500)));
    }
    final totals = _categoryTotals;
    final sorted = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.isNotEmpty ? sorted[0].value : 1;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecor(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_t('💸 Expense Breakdown', '💸 खर्चाचे विभाजन'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 14),
            ...sorted.map((entry) {
              final cat = [..._expenseCategories, ..._incomeCategories]
              .firstWhere((c) => c['key'] == entry.key, orElse: () => {'icon': '📦', 'label_en': entry.key, 'label_mr': entry.key, 'color': 0xFF546E7A});
              final catFromList = _expenseCategories.firstWhere((c) => c['key'] == entry.key,
                  orElse: () => {'icon': '📦', 'label_en': entry.key, 'label_mr': entry.key, 'color': 0xFF546E7A});
              final color = Color(catFromList['color'] as int);
              final label = _isMr ? (catFromList['label_mr'] ?? entry.key) : (catFromList['label_en'] ?? entry.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(catFromList['icon'] as String, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(label.toString(), style: const TextStyle(fontSize: 13))),
                    Text('₹${entry.value.toStringAsFixed(0)}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                    const SizedBox(width: 6),
                    Text('${(entry.value / _totalExpense * 100).toStringAsFixed(0)}%',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  ]),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: entry.value / maxVal,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade100,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ]),
              );
            }),
          ]),
        ),
      ],
    );
  }

  Widget _expenseRow(FarmExpense e, {bool showDelete = false}) {
    final catList = e.isIncome ? _incomeCategories : _expenseCategories;
    final cat = catList.firstWhere((c) => c['key'] == e.category,
        orElse: () => {'icon': '📦', 'color': 0xFF546E7A, 'label_en': e.category, 'label_mr': e.category});
    final color = Color(cat['color'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
          child: Center(child: Text(cat['icon'] as String, style: const TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.description, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(DateFormat('dd MMM yyyy').format(e.date),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
        ])),
        Text(
          '${e.isIncome ? '+' : '-'}₹${e.amount.toStringAsFixed(0)}',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15,
              color: e.isIncome ? Colors.green.shade700 : Colors.red.shade700),
        ),
        if (showDelete) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _deleteExpense(e),
            child: Icon(Icons.delete_outline, color: Colors.grey.shade400, size: 18),
          ),
        ],
      ]),
    );
  }

  Widget _balanceBox(String label, double amount, Color color) => Column(children: [
    Text(label, style: TextStyle(color: color.withOpacity(0.8), fontSize: 11)),
    const SizedBox(height: 4),
    Text('₹${_formatNum(amount.round())}',
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
  ]);

  Widget _miniStat(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
    child: Column(children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center),
    ]),
  );

  BoxDecoration _cardDecor() => BoxDecoration(
    color: Colors.white, borderRadius: BorderRadius.circular(16),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
  );

  String _formatNum(int n) {
    if (n.abs() >= 100000) return '${(n / 100000).toStringAsFixed(1)}L';
    if (n.abs() >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

class _AddExpenseSheet extends StatefulWidget {
  final bool isIncome;
  final String languageCode;
  final List<Map<String, dynamic>> expenseCategories;
  final List<Map<String, dynamic>> incomeCategories;
  final void Function(FarmExpense) onSave;

  const _AddExpenseSheet({
    required this.isIncome,
    required this.languageCode,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.onSave,
  });

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _selectedCategory;
  DateTime _date = DateTime.now();
  bool get _isMr => widget.languageCode == 'mr';
  String _t(String en, String mr) => _isMr ? mr : en;

  List<Map<String, dynamic>> get _cats => widget.isIncome ? widget.incomeCategories : widget.expenseCategories;

  void _submit() {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Enter a valid amount', 'वैध रक्कम टाका'))));
      return;
    }
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Select a category', 'श्रेणी निवडा'))));
      return;
    }
    widget.onSave(FarmExpense(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      category: _selectedCategory!,
      description: _descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : _selectedCategory!,
      amount: amount,
      date: _date,
      isIncome: widget.isIncome,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isIncome ? Colors.green.shade700 : Colors.red.shade700;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(widget.isIncome ? Icons.add_circle : Icons.remove_circle, color: color),
            const SizedBox(width: 8),
            Text(
              widget.isIncome ? _t('Add Income', 'उत्पन्न जोडा') : _t('Add Expense', 'खर्च जोडा'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color),
            ),
          ]),
          const SizedBox(height: 16),
          // Amount
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
            decoration: InputDecoration(
              labelText: _t('Amount (₹)', 'रक्कम (₹)'),
              prefixText: '₹ ',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: 2)),
            ),
          ),
          const SizedBox(height: 12),
          // Category
          Text(_t('Category', 'श्रेणी'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey.shade700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _cats.map((c) {
              final selected = _selectedCategory == c['key'];
              final catColor = Color(c['color'] as int);
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = c['key']),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? catColor.withOpacity(0.15) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: selected ? catColor : Colors.grey.shade300),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(c['icon'] as String, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(_isMr ? (c['label_mr'] as String) : (c['label_en'] as String),
                        style: TextStyle(fontSize: 12, color: selected ? catColor : Colors.black87, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                  ]),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // Description
          TextField(
            controller: _descCtrl,
            decoration: InputDecoration(
              labelText: _t('Description (optional)', 'वर्णन (पर्यायी)'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          // Date
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context, initialDate: _date,
                firstDate: DateTime(2020), lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _date = picked);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today, size: 16, color: Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                Text(DateFormat('dd MMM yyyy').format(_date), style: const TextStyle(fontSize: 14)),
                const Spacer(),
                Text(_t('Change', 'बदला'), style: TextStyle(color: color, fontSize: 12)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: color, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('Save', 'जतन करा'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _amountCtrl.dispose(); _descCtrl.dispose(); super.dispose(); }
}