import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

void main() => runApp(const SpendGuideApp());

class SpendGuideApp extends StatelessWidget {
  const SpendGuideApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C5CE7))),
      home: const HomePage(),
    );
  }
}

class Budget {
  String name; double total; String icon; Color color;
  Budget({required this.name, required this.total, required this.icon, required this.color});
  Map<String, dynamic> toJson() => {'name': name, 'total': total, 'icon': icon, 'color': color.value};
  factory Budget.fromJson(Map<String, dynamic> j) => Budget(name: j['name'], total: (j['total'] as num).toDouble(), icon: j['icon'], color: Color(j['color']));
}

class Expense {
  String title; double amount; String budgetName; DateTime date;
  Expense({required this.title, required this.amount, required this.budgetName, required this.date});
  Map<String, dynamic> toJson() => {'title': title, 'amount': amount, 'budgetName': budgetName, 'date': date.toIso8601String()};
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(title: j['title'], amount: (j['amount'] as num).toDouble(), budgetName: j['budgetName'], date: DateTime.parse(j['date']));
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Budget> budgets = [];
  List<Expense> expenses = [];
  String selectedBudget = 'All';
  final iconsMap = {'Clothes': Icons.checkroom, 'Rent': Icons.home, 'School Fees': Icons.school, 'Children': Icons.child_care, 'Outing': Icons.celebration, 'Food': Icons.fastfood, 'Transport': Icons.directions_bus, 'Other': Icons.category};

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final bList = prefs.getStringList('budgets') ?? [];
      if (bList.isEmpty) {
        budgets = [
          Budget(name: 'Clothes', total: 0, icon: 'Clothes', color: const Color(0xFF6C5CE7)),
          Budget(name: 'Rent', total: 0, icon: 'Rent', color: const Color(0xFF00B894)),
          Budget(name: 'School Fees', total: 0, icon: 'School Fees', color: const Color(0xFFE17055)),
          Budget(name: 'Children', total: 0, icon: 'Children', color: const Color(0xFFFDCB6E)),
          Budget(name: 'Outing', total: 0, icon: 'Outing', color: const Color(0xFFE84393)),
          Budget(name: 'Food', total: 0, icon: 'Food', color: const Color(0xFF0984E3)),
        ];
      } else {
        budgets = bList.map((e) => Budget.fromJson(jsonDecode(e))).toList();
      }
      final eList = prefs.getStringList('expenses') ?? [];
      expenses = eList.map((e) => Expense.fromJson(jsonDecode(e))).toList();
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('budgets', budgets.map((e) => jsonEncode(e.toJson())).toList());
    await prefs.setStringList('expenses', expenses.map((e) => jsonEncode(e.toJson())).toList());
  }

  double spentFor(String name) => expenses.where((e) => e.budgetName == name).fold(0, (s, e) => s + e.amount);
  double totalBudget() => budgets.fold(0, (s, b) => s + b.total);
  double totalSpent() => expenses.fold(0, (s, e) => s + e.amount);

  Widget animatedMoney(double value, double size, Color color) {
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: value), duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic,
      builder: (_, val, __) => Text('₦${NumberFormat('#,##0').format(val)}', style: TextStyle(fontSize: size, fontWeight: FontWeight.bold, color: color)));
  }

  void _showAddBudget() {
    final nameCtrl = TextEditingController(); final amountCtrl = TextEditingController();
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Create New Budget', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 16),
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Budget name e.g. Church, Data', border: OutlineInputBorder())), const SizedBox(height: 12),
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₦)', border: OutlineInputBorder())), const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C5CE7), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: () { if (nameCtrl.text.isNotEmpty) { setState(() => budgets.add(Budget(name: nameCtrl.text, total: double.tryParse(amountCtrl.text) ?? 0, icon: 'Other', color: const Color(0xFF6C5CE7)))); _save(); Navigator.pop(context); } },
            child: const Text('Create Budget', style: TextStyle(color: Colors.white)))), const SizedBox(height: 20),
        ])));
  }

  void _showAddExpense() {
    final titleCtrl = TextEditingController(); final amountCtrl = TextEditingController();
    String budgetName = budgets.isNotEmpty ? budgets[0].name : 'Other';
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Add Expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 16),
          DropdownButtonFormField<String>(value: budgetName, decoration: const InputDecoration(labelText: 'Which Budget?', border: OutlineInputBorder()),
            items: budgets.map((b) => DropdownMenuItem(value: b.name, child: Text(b.name))).toList(), onChanged: (v) => budgetName = v!), const SizedBox(height: 12),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'What did you buy?', border: OutlineInputBorder())), const SizedBox(height: 12),
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₦)', border: OutlineInputBorder())), const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C5CE7), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: () { if (titleCtrl.text.isNotEmpty && amountCtrl.text.isNotEmpty) { setState(() => expenses.insert(0, Expense(title: titleCtrl.text, amount: double.tryParse(amountCtrl.text) ?? 0, budgetName: budgetName, date: DateTime.now()))); _save(); Navigator.pop(context); } },
            child: const Text('Add Expense', style: TextStyle(color: Colors.white)))), const SizedBox(height: 20),
        ])));
  }

  void _editBudget(Budget b) {
    final ctrl = TextEditingController(text: b.total.toStringAsFixed(0));
    showDialog(context: context, builder: (_) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('Edit ${b.name} Budget'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(prefixText: '₦ ', border: OutlineInputBorder())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () { setState(() => b.total = double.tryParse(ctrl.text) ?? b.total); _save(); Navigator.pop(context); }, child: const Text('Save'))]));
  }

  @override
  Widget build(BuildContext context) {
    final filtered = selectedBudget == 'All' ? expenses : expenses.where((e) => e.budgetName == selectedBudget).toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: AppBar(title: const Text('SpendGuide', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.transparent, elevation: 0,
        actions: [IconButton(onPressed: _showAddBudget, icon: const Icon(Icons.add_circle_outline))]),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 600), width: double.infinity, padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)]), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total Remaining', style: TextStyle(color: Colors.white70)), const SizedBox(height: 6),
            animatedMoney(totalBudget() - totalSpent(), 32, Colors.white), const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Spent: ₦${NumberFormat('#,##0').format(totalSpent())}', style: const TextStyle(color: Colors.white)),
              Text('Total: ₦${NumberFormat('#,##0').format(totalBudget())}', style: const TextStyle(color: Colors.white)),
            ]),
          ])),
        const SizedBox(height: 20),
        const Text('My Budgets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 12),
        SizedBox(height: 170, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: budgets.length, itemBuilder: (_, i) {
          final b = budgets[i]; final spent = spentFor(b.name); final remain = b.total - spent;
          final pct = b.total == 0 ? 0.0 : (spent / b.total).clamp(0, 1);
          return GestureDetector(onTap: () => setState(() => selectedBudget = selectedBudget == b.name ? 'All' : b.name),
            child: AnimatedContainer(duration: const Duration(milliseconds: 300), width: 160, margin: const EdgeInsets.only(right: 12), padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: selectedBudget == b.name ? b.color : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: selectedBudget == b.name ? b.color : Colors.grey.shade200)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(backgroundColor: selectedBudget == b.name ? Colors.white24 : b.color.withOpacity(0.1), child: Icon(iconsMap[b.icon] ?? Icons.category, color: selectedBudget == b.name ? Colors.white : b.color)),
                const SizedBox(height: 12),
                Text(b.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: selectedBudget == b.name ? Colors.white : Colors.black)),
                const SizedBox(height: 4),
                Text('₦${NumberFormat('#,##0').format(remain)} left', style: TextStyle(color: selectedBudget == b.name ? Colors.white70 : Colors.grey)),
                const SizedBox(height: 10),
                ClipRRect(borderRadius: BorderRadius.circular(10), child: TweenAnimationBuilder<double>(tween: Tween<double>(begin: 0.0, end: pct.toDouble()), duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
                  builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: selectedBudget == b.name ? Colors.white24 : Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(selectedBudget == b.name ? Colors.white : b.color)))),
                const SizedBox(height: 8),
                GestureDetector(onTap: () => _editBudget(b), child: Text('Tap to set budget • ${b.total == 0 ? 'Set' : '₦${NumberFormat('#,##0').format(b.total)}'}', style: TextStyle(fontSize: 11, color: selectedBudget == b.name ? Colors.white : Colors.grey))),
              ])));
        })),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(selectedBudget == 'All' ? 'All Expenses' : '$selectedBudget Expenses', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          if (selectedBudget != 'All') TextButton(onPressed: () => setState(() => selectedBudget = 'All'), child: const Text('Show All')),
        ]), const SizedBox(height: 10),
        if (filtered.isEmpty) Container(padding: const EdgeInsets.all(30), width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: const Column(children: [Icon(Icons.wallet, size: 50, color: Colors.grey), SizedBox(height: 10), Text('No expenses yet in this budget', style: TextStyle(color: Colors.grey))])),
        ...filtered.map((e) => Container(margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: const Color(0xFF6C5CE7).withOpacity(0.1), child: Icon(iconsMap[e.budgetName] ?? Icons.category, color: const Color(0xFF6C5CE7))),
            title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${e.budgetName} • ${DateFormat('MMM d, h:mm a').format(e.date)}'),
            trailing: Text('-₦${NumberFormat('#,##0').format(e.amount)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            onLongPress: () { setState(() => expenses.remove(e)); _save(); },
          ))),
      ])),
      floatingActionButton: Column(mainAxisSize: MainAxisSize.min, children: [
        FloatingActionButton.small(onPressed: _showAddBudget, heroTag: 'budget', backgroundColor: Colors.white, child: const Icon(Icons.account_balance_wallet, color: Color(0xFF6C5CE7))),
        const SizedBox(height: 10),
        FloatingActionButton.extended(onPressed: _showAddExpense, heroTag: 'expense', backgroundColor: const Color(0xFF6C5CE7), icon: const Icon(Icons.add, color: Colors.white), label: const Text('Add Expense', style: TextStyle(color: Colors.white))),
      ]),
    );
  }
}