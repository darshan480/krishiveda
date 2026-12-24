import 'package:flutter/material.dart';

import '../../../../agents/specialized/finance_risk_agent.dart';
import '../../../../data/models/farm_model.dart';
import '../../../../data/models/finance_model.dart' hide LoanRecord;
import '../../../../data/models/service_models.dart';
import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Financial & Loan Management screen using integer-paise SQLite records.
class FinanceLoansScreen extends StatefulWidget {
  const FinanceLoansScreen({
    super.key,
    required this.financeRepository,
    required this.servicesRepository,
    required this.dashboardController,
  });

  final FinanceRepository financeRepository;
  final SqliteServicesRepository servicesRepository;
  final DashboardController dashboardController;

  @override
  State<FinanceLoansScreen> createState() => _FinanceLoansScreenState();
}

class _FinanceLoansScreenState extends State<FinanceLoansScreen> {
  List<ExpenseRecord> _expenses = <ExpenseRecord>[];
  List<IncomeRecord> _income = <IncomeRecord>[];
  List<LoanRecord> _loans = <LoanRecord>[];
  bool _loading = true;

  static const List<String> _expenseCategories = <String>[
    'seeds',
    'fertilizer',
    'irrigation',
    'labor',
    'equipment',
    'transportation',
    'storage',
    'other',
  ];

  static const List<String> _incomeSources = <String>[
    'crop_sales',
    'waste_sales',
    'equipment_rental',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    setState(() => _loading = true);
    final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
      widget.financeRepository.listExpensesByOwner(uid),
      widget.financeRepository.listIncomeByOwner(uid),
      widget.servicesRepository.listLoansByOwner(uid),
    ]);
    if (!mounted) return;
    setState(() {
      _expenses = results[0] as List<ExpenseRecord>;
      _income = results[1] as List<IncomeRecord>;
      _loans = results[2] as List<LoanRecord>;
      _loading = false;
    });
  }

  Future<void> _addExpenseDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    final List<Farm> farms = widget.dashboardController.state.activeFarms;
    if (uid == null || farms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a farm first before logging expenses.')),
      );
      return;
    }
    String cat = _expenseCategories.first;
    final TextEditingController descCtrl = TextEditingController();
    final TextEditingController amtCtrl = TextEditingController();

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Record Farm Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: cat,
              items: _expenseCategories
                  .map(
                    (String c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c.toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) cat = v;
              },
            ),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description *'),
            ),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (INR) *'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? inr = double.tryParse(amtCtrl.text.trim());
              if (descCtrl.text.trim().isEmpty || inr == null || inr < 0) return;
              await widget.financeRepository.createExpense(
                ExpenseRecord(
                  ownerId: uid,
                  farmId: farms.first.id,
                  category: cat,
                  description: descCtrl.text.trim(),
                  amountPaise: (inr * 100).round(),
                  incurredAt: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) await _load();
  }

  Future<void> _addIncomeDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    final List<Farm> farms = widget.dashboardController.state.activeFarms;
    if (uid == null || farms.isEmpty) return;
    String src = _incomeSources.first;
    final TextEditingController descCtrl = TextEditingController();
    final TextEditingController amtCtrl = TextEditingController();

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Record Farm Income'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: src,
              items: _incomeSources
                  .map(
                    (String s) => DropdownMenuItem<String>(
                      value: s,
                      child: Text(s.replaceAll('_', ' ').toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) src = v;
              },
            ),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description *'),
            ),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (INR) *'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? inr = double.tryParse(amtCtrl.text.trim());
              if (descCtrl.text.trim().isEmpty || inr == null || inr < 0) return;
              await widget.financeRepository.createIncome(
                IncomeRecord(
                  ownerId: uid,
                  farmId: farms.first.id,
                  sourceType: src,
                  description: descCtrl.text.trim(),
                  amountPaise: (inr * 100).round(),
                  receivedAt: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) await _load();
  }

  Future<void> _addLoanDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final TextEditingController lenderCtrl = TextEditingController();
    final TextEditingController purposeCtrl = TextEditingController();
    final TextEditingController amtCtrl = TextEditingController();
    final TextEditingController rateCtrl = TextEditingController(text: '7.0');
    final TextEditingController tenureCtrl = TextEditingController(text: '12');

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Add Loan Record'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: lenderCtrl,
                decoration: const InputDecoration(labelText: 'Lender Name *'),
              ),
              TextField(
                controller: purposeCtrl,
                decoration: const InputDecoration(labelText: 'Loan Purpose *'),
              ),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Principal (INR) *'),
              ),
              TextField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Interest Rate (% p.a.)'),
              ),
              TextField(
                controller: tenureCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tenure (Months)'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? principal = double.tryParse(amtCtrl.text.trim());
              final double rate = double.tryParse(rateCtrl.text.trim()) ?? 0;
              final int tenure = int.tryParse(tenureCtrl.text.trim()) ?? 12;
              if (lenderCtrl.text.trim().isEmpty ||
                  purposeCtrl.text.trim().isEmpty ||
                  principal == null ||
                  principal <= 0) {
                return;
              }
              await widget.servicesRepository.createLoan(
                LoanRecord(
                  ownerId: uid,
                  lenderName: lenderCtrl.text.trim(),
                  purpose: purposeCtrl.text.trim(),
                  principalPaise: (principal * 100).round(),
                  interestRatePct: rate,
                  tenureMonths: tenure,
                  startDate: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final int totalExp = _expenses.fold<int>(0, (int s, ExpenseRecord e) => s + e.amountPaise);
    final int totalInc = _income.fold<int>(0, (int s, IncomeRecord i) => s + i.amountPaise);
    final int net = totalInc - totalExp;
    final double? margin = totalInc > 0 ? (net / totalInc) * 100.0 : null;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Finance & Loans'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Summary'),
              Tab(text: 'Ledger'),
              Tab(text: 'Loans & EMI'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: <Widget>[
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Total Income: ${FarmFinanceCalculator.formatInr(totalInc)}'),
                              Text('Total Expenses: ${FarmFinanceCalculator.formatInr(totalExp)}'),
                              const Divider(),
                              Text(
                                'Net Profit / Loss: ${FarmFinanceCalculator.formatInr(net)}'
                                '${margin != null ? ' (${margin.toStringAsFixed(1)}%)' : ''}',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _addExpenseDialog,
                              icon: const Icon(Icons.remove_circle_outline),
                              label: const Text('Add Expense'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: _addIncomeDialog,
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text('Add Income'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      ..._income.map(
                        (IncomeRecord i) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.arrow_downward_rounded, color: Colors.green),
                            title: Text(i.description),
                            subtitle: Text(i.sourceType),
                            trailing: Text(FarmFinanceCalculator.formatInr(i.amountPaise)),
                          ),
                        ),
                      ),
                      ..._expenses.map(
                        (ExpenseRecord e) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.arrow_upward_rounded, color: Colors.red),
                            title: Text(e.description),
                            subtitle: Text(e.category),
                            trailing: Text(FarmFinanceCalculator.formatInr(e.amountPaise)),
                          ),
                        ),
                      ),
                      if (_income.isEmpty && _expenses.isEmpty)
                        const Center(child: Text('No financial entries recorded yet.')),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _addLoanDialog,
                        icon: const Icon(Icons.account_balance_outlined),
                        label: const Text('Add Loan Record'),
                      ),
                      const SizedBox(height: 12),
                      if (_loans.isEmpty)
                        const Text('No loan records stored.')
                      else
                        ..._loans.map((LoanRecord l) {
                          final int emi = FarmFinanceCalculator.calculateMonthlyEmiPaise(
                            principalPaise: l.principalPaise,
                            annualInterestPct: l.interestRatePct,
                            tenureMonths: l.tenureMonths,
                          );
                          return Card(
                            child: ListTile(
                              title: Text('${l.lenderName} (${l.purpose})'),
                              subtitle: Text(
                                'Principal: ${FarmFinanceCalculator.formatInr(l.principalPaise)} • '
                                'Outstanding: ${FarmFinanceCalculator.formatInr(l.outstandingPaise ?? l.principalPaise)} • '
                                'Est. EMI: ${FarmFinanceCalculator.formatInr(emi)}/mo (${l.interestRatePct}% p.a.)',
                              ),
                              trailing: Chip(label: Text(l.status)),
                            ),
                          );
                        }),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
