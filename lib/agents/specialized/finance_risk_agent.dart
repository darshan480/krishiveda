import 'dart:math' as math;

import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import 'specialized_agent_base.dart';

/// Optional future integration interface for government schemes & crop insurance.
abstract interface class SchemeAndInsuranceProvider {
  Future<List<String>> findMatchingSchemes({
    String? state,
    String? cropName,
  });
}

/// Pure precision-safe financial & EMI calculator (no external APIs).
abstract final class FarmFinanceCalculator {
  /// Computes monthly EMI in integer paise using standard reducing-balance
  /// formula, handling `annualInterestPct == 0` accurately.
  static int calculateMonthlyEmiPaise({
    required int principalPaise,
    required double annualInterestPct,
    required int tenureMonths,
  }) {
    if (principalPaise <= 0 || tenureMonths <= 0) {
      return 0;
    }
    if (annualInterestPct <= 0) {
      return (principalPaise / tenureMonths).round();
    }
    final double r = (annualInterestPct / 12.0) / 100.0;
    final double factor = math.pow(1 + r, tenureMonths).toDouble();
    final double emi = (principalPaise * r * factor) / (factor - 1);
    return emi.round();
  }

  static String formatInr(int paise) {
    final double inr = paise / 100.0;
    return '₹${inr.toStringAsFixed(2)}';
  }
}

/// Agent 4: Finance & Risk Agent (offline integer-paise math & informational guidance).
class FinanceRiskAgent extends SpecializedKrishivedaAgent {
  FinanceRiskAgent({this.schemeProvider});

  final SchemeAndInsuranceProvider? schemeProvider;

  @override
  String get agentId => 'finance_risk';
  @override
  String get agentName => 'Finance & Risk Agent';
  @override
  AgentDomain get domain => AgentDomain.financeAndRisk;
  @override
  bool get supportsOfflineExecution => true;

  @override
  List<String> get supportedIntents => const <String>[
        'loan_affordability',
        'government_scheme_assistance',
      ];

  @override
  List<String> get supportedCapabilities => supportedIntents;

  @override
  List<String> get requiredContext =>
      const <String>['financialContext', 'farmContext'];

  @override
  List<String> get availableTools => const <String>['read_financial_summary'];

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final String intent =
        (context.metadata['primaryIntent'] as String?) ?? 'loan_affordability';
    final FinancialContext? fin = context.financialContext;
    final List<String> missing = <String>[];
    final List<String> evidence = <String>[];
    final List<String> risks = <String>[];

    if (intent == 'government_scheme_assistance') {
      if (schemeProvider == null) {
        missing.add('government_schemes_repository');
      }
      return SpecializedAgentReport(
        agentId: agentId,
        agentName: agentName,
        domain: domain,
        supportedIntents: supportedIntents,
        supportedCapabilities: supportedCapabilities,
        requiredContext: requiredContext,
        availableTools: availableTools,
        supportsOffline: supportsOfflineExecution,
        summary:
            'Government scheme & crop insurance eligibility matching awaits Gauri\'s Schemes/Insurance repository. '
            'Keep your farm location, land area, and active crop records updated locally so eligibility checks can run accurately once connected.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'Scheme repository not yet connected',
        riskIndicators: risks,
        proposedActions: const <String>[],
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
        disclaimer:
            'Informational only; official scheme and insurance eligibility is determined by government portals.',
      ).toAgentResult();
    }

    if (fin == null) {
      missing.add('financial_records');
      return SpecializedAgentReport(
        agentId: agentId,
        agentName: agentName,
        domain: domain,
        supportedIntents: supportedIntents,
        supportedCapabilities: supportedCapabilities,
        requiredContext: requiredContext,
        availableTools: availableTools,
        supportsOffline: supportsOfflineExecution,
        summary:
            'No local expense or income records found. Add farm expenses and harvest income before running profit/loss or loan affordability estimates.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'No financial records',
        riskIndicators: risks,
        proposedActions: const <String>[],
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
      ).toAgentResult();
    }

    final int income = fin.totalIncomePaise;
    final int expenses = fin.totalExpensesPaise;
    final int net = fin.netBalancePaise;
    evidence.add('Income: ${FarmFinanceCalculator.formatInr(income)}');
    evidence.add('Expenses: ${FarmFinanceCalculator.formatInr(expenses)}');
    evidence.add('Net Balance: ${FarmFinanceCalculator.formatInr(net)}');

    final double? marginPct = income > 0 ? (net / income) * 100.0 : null;
    if (net < 0) {
      risks.add('Recorded expenses currently exceed recorded income.');
    }

    final int? loanPrincipalPaise =
        context.metadata['loanPrincipalPaise'] as int?;
    final double? annualRate =
        (context.metadata['annualInterestPct'] as num?)?.toDouble();
    final int? tenureMonths = context.metadata['tenureMonths'] as int?;

    final StringBuffer sb = StringBuffer()
      ..writeln(
        'Financial Summary (from local SQLite ledger): '
        'Income ${FarmFinanceCalculator.formatInr(income)}, '
        'Expenses ${FarmFinanceCalculator.formatInr(expenses)}, '
        'Net ${FarmFinanceCalculator.formatInr(net)}'
        '${marginPct != null ? ' (Margin: ${marginPct.toStringAsFixed(1)}%)' : ''}.',
      );

    if (loanPrincipalPaise != null &&
        annualRate != null &&
        tenureMonths != null) {
      final int emiPaise = FarmFinanceCalculator.calculateMonthlyEmiPaise(
        principalPaise: loanPrincipalPaise,
        annualInterestPct: annualRate,
        tenureMonths: tenureMonths,
      );
      sb.writeln(
        'Estimated Monthly EMI: ${FarmFinanceCalculator.formatInr(emiPaise)} '
        '(Principal ${FarmFinanceCalculator.formatInr(loanPrincipalPaise)}, '
        '${annualRate.toStringAsFixed(2)}% p.a., $tenureMonths months).',
      );
    } else {
      missing.add('loan_parameters_for_emi');
    }

    return SpecializedAgentReport(
      agentId: agentId,
      agentName: agentName,
      domain: domain,
      supportedIntents: supportedIntents,
      supportedCapabilities: supportedCapabilities,
      requiredContext: requiredContext,
      availableTools: availableTools,
      supportsOffline: supportsOfflineExecution,
      summary: sb.toString().trim(),
      evidenceSummary: evidence,
      missingInformation: missing,
      dataFreshness: 'Local SQLite integer-paise ledger',
      riskIndicators: risks,
      proposedActions: const <String>[],
      requiresUserApproval: false,
      isOfflineGenerated: context.isOffline,
      disclaimer:
          'Informational financial estimate only; does not guarantee loan approval or execute transactions.',
    ).toAgentResult();
  }
}
