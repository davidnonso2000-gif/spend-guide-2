import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';

void main() => runApp(SpendGuideApp());

class SpendGuideApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendGuide',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green, useMaterial3: true),
      home: HomePage(),
    );
  }
}

class Expense {
  String title; double amount; String category; DateTime date;
  Expense({required this.title, required this.amount, required this.category, required this.date});
  Map<String, dynamic> toJson() => {'title': title, 'amount': amount, 'category': category, 'date': date.toIso8601String()};
  factory Expense.fromJson(Map<String, dynamic> j) => Expense(title: j['title'], amount: (j['amount'] as num).toDouble(), category: j['category'], date: DateTime.parse(j['date']));
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Expense> expenses = [];
  String currency = 'NGN';
  double budget = 50000;
  String filter = 'All';
  String period = 'Monthly';

  final currencies = {'NGN':'₦','USD':'\$','EUR':'€','GBP':'£','KES':'KSh','GHS':'GH₵','ZAR':'R','INR':'₹','CAD':'C\$','AUD':'A\$','JPY':'¥','BRL':'R\$','CNY':'¥','KRW':'₩','AED':'د.إ','SAR':'﷼','PHP':'₱','IDR':'Rp','PKR':'₨','BDT':'৳','NGN2':'₦'};
  final categories = ['Food','Transport','Housing','Data / Airtime','Health','Shopping','Family','Education','Entertainment','Other'];
  final catColors = [Colors.green, Colors.blue, Colors.orange, Colors.purple, Colors.red, Colors.teal, Colors.pink, Colors.brown, Colors.indigo, Colors.grey];

  @override
  void initState(){ super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final d = p.getString('expenses');
    if(d != null) setState(()=> expenses = (jsonDecode(d) as List).map((e)=>Expense.fromJson(e)).toList());
    setState((){
      currency = p.getString('currency') ?? 'NGN';
      budget = p.getDouble('budget') ?? 50000;
      period = p.getString('period') ?? 'Monthly';
    });
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    p.setString('expenses', jsonEncode(expenses.map((e)=>e.toJson()).toList()));
    p.setString('currency', currency);
    p.setDouble('budget', budget);
    p.setString('period', period);
  }

  String get sym => currencies[currency] ?? '₦';
  List<Expense> get filtered {
    final now = DateTime.now();
    if(filter=='Today') return expenses.where((e)=> e.date.day==now.day && e.date.month==now.month && e.date.year==now.year).toList();
    if(filter=='This Week') return expenses.where((e)=> now.difference(e.date).inDays < 7).toList();
    if(filter=='This Month') return expenses.where((e)=> e.date.month==now.month && e.date.year==now.year).toList();
    return expenses;
  }
  double get total => filtered.fold(0,(s,e)=>s+e.amount);
  double get left => budget - total;

  void _add() {
    String title=''; String amt=''; String cat=categories[0];
    showDialog(context: context, builder: (_)=> AlertDialog(
      title: Text('Add Expense'),
      content: Column(mainAxisSize: MainAxisSize.min, children:[
        TextField(decoration: InputDecoration(labelText: 'What did you spend on? e.g Lunch'), onChanged:(v)=>title=v),
        TextField(decoration: InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number, onChanged:(v)=>amt=v),
        SizedBox(height:10),
        DropdownButton<String>(value:cat,isExpanded:true,items:categories.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setState(()=>cat=v!)),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(context),child:Text('Cancel')),
        ElevatedButton(onPressed:(){
          if(title.isEmpty||amt.isEmpty) return;
          setState(()=> expenses.add(Expense(title:title,amount:double.tryParse(amt)??0,category:cat,date:DateTime.now())));
          _save(); Navigator.pop(context);
        },child:Text('Save')),
      ],
    ));
  }

  void _setBudget(){
    String b='';
    showDialog(context: context, builder:(_)=> AlertDialog(title:Text('Set Budget'), content: Column(mainAxisSize: MainAxisSize.min, children:[
      TextField(keyboardType:TextInputType.number, decoration:InputDecoration(labelText:'Budget Amount'), onChanged:(v)=>b=v),
      DropdownButton<String>(value:period,isExpanded:true,items:['Daily','Weekly','Monthly'].map((p)=>DropdownMenuItem(value:p,child:Text(p))).toList(),onChanged:(v)=>setState(()=>period=v!)),
    ]), actions:[ElevatedButton(onPressed:(){ setState(()=> budget=double.tryParse(b)??budget); _save(); Navigator.pop(context); },child:Text('Save'))]));
  }

  @override
  Widget build(BuildContext context){
    Map<String,double> byCat={};
    for(var e in filtered) byCat[e.category]=(byCat[e.category]??0)+e.amount;
    return Scaffold(
      appBar: AppBar(title:Text('SpendGuide'), backgroundColor: Colors.green, foregroundColor: Colors.white, actions:[
        DropdownButton<String>(value:currency, underline:SizedBox(), dropdownColor:Colors.green, icon:Icon(Icons.attach_money,color:Colors.white),
          items: currencies.keys.map((k)=>DropdownMenuItem(value:k,child:Text(k,style:TextStyle(color:Colors.white)))).toList(),
          onChanged:(v)=>setState((){currency=v!;_save();})),
        IconButton(icon:Icon(Icons.settings), onPressed:_setBudget),
      ]),
      body: Column(children:[
        Container(width:double.infinity, padding:EdgeInsets.all(16), color:Colors.green[50], child:Column(children:[
          Text('$period Budget • $filter', style:TextStyle(color:Colors.grey)),
          Text('$sym ${budget.toStringAsFixed(0)}', style:TextStyle(fontSize:28,fontWeight:FontWeight.bold)),
          SizedBox(height:8),
          LinearProgressIndicator(value: budget>0 ? (total/budget).clamp(0,1):0, backgroundColor:Colors.grey[300], color: left<0?Colors.red:Colors.green, minHeight:8),
          SizedBox(height:8),
          Row(mainAxisAlignment:MainAxisAlignment.spaceBetween, children:[
            Text('Spent: $sym ${total.toStringAsFixed(0)}'),
            Text('Left: $sym ${left.toStringAsFixed(0)}', style:TextStyle(fontWeight:FontWeight.bold,color:left<0?Colors.red:Colors.green)),
          ]),
          SizedBox(height:8),
          Row(mainAxisAlignment:MainAxisAlignment.center, children:['All','Today','This Week','This Month'].map((f)=> Padding(padding:EdgeInsets.symmetric(horizontal:4), child:ChoiceChip(label:Text(f), selected:filter==f, onSelected:(_)=>setState(()=>filter=f)))).toList()),
        ])),
        if(byCat.isNotEmpty) Container(height:150, padding:EdgeInsets.all(10), child: PieChart(PieChartData(sections: byCat.entries.map((e){
          int idx=categories.indexOf(e.key); if(idx<0) idx=9;
          return PieChartSectionData(value:e.value, title:'${e.key}\n${((e.value/total)*100).toStringAsFixed(0)}%', color:catColors[idx], radius:55, titleStyle:TextStyle(fontSize:10,color:Colors.white,fontWeight:FontWeight.bold));
        }).toList(), sectionsSpace:2, centerSpaceRadius:20))),
        Expanded(child: filtered.isEmpty ? Center(child:Text('No expenses yet.\nTap + to add one.',textAlign:TextAlign.center)) : ListView.builder(itemCount:filtered.length, itemBuilder:(_,i){
          final e=filtered[filtered.length-1-i];
          int idx=categories.indexOf(e.category); if(idx<0) idx=9;
          return Dismissible(key:Key(e.date.toIso8601String()+i.toString()), direction:DismissDirection.endToStart, background:Container(color:Colors.red, alignment:Alignment.centerRight, padding:EdgeInsets.only(right:16), child:Icon(Icons.delete,color:Colors.white)), onDismissed:(_){ setState(()=>expenses.remove(e)); _save(); },
          child: ListTile(leading:CircleAvatar(backgroundColor:catColors[idx], child:Text(e.category[0],style:TextStyle(color:Colors.white))), title:Text(e.title), subtitle:Text('${e.category} • ${e.date.day}/${e.date.month}/${e.date.year}'), trailing:Text('$sym ${e.amount.toStringAsFixed(0)}', style:TextStyle(fontWeight:FontWeight.bold))));
        })),
      ]),
      floatingActionButton: FloatingActionButton(backgroundColor:Colors.green, onPressed:_add, child:Icon(Icons.add, color:Colors.white)),
    );
  }
}