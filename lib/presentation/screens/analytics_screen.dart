import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../data/providers.dart';
import '../../data/expense.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String currency = 'PKR';

  int? selectedGroupId;

  String selectedScope = 'All Expenses';

  bool hideAmounts = false;

  static const chartColors = [
    Color(0xFF245B91),
    Color(0xFF16A34A),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF0891B2),
    Color(0xFF64748B),
    Color(0xFFDC2626),
  ];

  // ================= MONEY HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  String displayMoney(int cents) {
    return hideAmounts ? '$currency ••••••' : '$currency ${money(cents)}';
  }

  String percentage(int value, int total) {
    if (total == 0) return '0%';

    return '${(value * 100 / total).toStringAsFixed(1)}%';
  }

  Color chartColor(int index) {
    return chartColors[index % chartColors.length];
  }

  String groupName(int groupId, List<ExpenseGroup> groups) {
    return groups.where((group) => group.id == groupId).firstOrNull?.name ??
        'Unknown Group';
  }

  // ================= SUMMARY CARD =================

  Widget overviewCard({
    required int total,
    required int expenseCount,
    required int groupCount,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12365B), Color(0xFF245B91)],

          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Expense Amount',

                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),

              IconButton(
                tooltip: hideAmounts ? 'Show amounts' : 'Hide amounts',

                onPressed: () {
                  setState(() {
                    hideAmounts = !hideAmounts;
                  });
                },

                icon: Icon(
                  hideAmounts
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            displayMoney(total),

            style: const TextStyle(
              color: Colors.white,

              fontSize: 30,

              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(Icons.receipt_long_outlined, color: Colors.white70),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  '$expenseCount Expenses',

                  style: const TextStyle(color: Colors.white),
                ),
              ),

              const Icon(Icons.groups_outlined, color: Colors.white70),

              const SizedBox(width: 8),

              Text(
                '$groupCount Groups',

                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= STATISTIC CARD =================

  Widget statisticCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              width: 44,

              height: 44,

              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),

                borderRadius: BorderRadius.circular(12),
              ),

              child: Icon(icon, color: color),
            ),

            const SizedBox(height: 12),

            Text(title, style: Theme.of(context).textTheme.bodySmall),

            const SizedBox(height: 6),

            Text(
              value,

              style: TextStyle(
                fontSize: 19,

                fontWeight: FontWeight.bold,

                color: color,
              ),
            ),

            if (subtitle != null) ...[
              const SizedBox(height: 6),

              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  // ================= RESPONSIVE STATISTICS =================

  Widget statisticsGrid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 850
            ? 4
            : width >= 360
            ? 2
            : 1;

        final cardWidth = (width - (columns - 1) * 10) / columns;

        return Wrap(
          spacing: 10,

          runSpacing: 10,

          children: [
            for (final child in children)
              SizedBox(width: cardWidth, child: child),
          ],
        );
      },
    );
  }

  // ================= FILTERS =================

  Widget filtersCard(List<String> currencies, List<ExpenseGroup> groups) {
    final validGroup = groups.any((group) => group.id == selectedGroupId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Row(
              children: [
                Icon(Icons.filter_list),

                SizedBox(width: 10),

                Text(
                  'Analytics Filters',

                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              key: ValueKey('currency-$currency'),

              initialValue: currency,

              isExpanded: true,

              decoration: InputDecoration(
                labelText: 'Currency',

                prefixIcon: const Icon(Icons.currency_exchange),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              items: currencies.map((code) {
                return DropdownMenuItem<String>(value: code, child: Text(code));
              }).toList(),

              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    currency = value;
                  });
                }
              },
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<int>(
              key: ValueKey('group-$selectedGroupId'),

              initialValue: validGroup ? selectedGroupId : -1,

              isExpanded: true,

              decoration: InputDecoration(
                labelText: 'Group',

                prefixIcon: const Icon(Icons.groups_outlined),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),

              items: [
                const DropdownMenuItem<int>(
                  value: -1,

                  child: Text('All Groups'),
                ),

                for (final group in groups)
                  DropdownMenuItem<int>(
                    value: group.id,

                    child: Text(group.name, overflow: TextOverflow.ellipsis),
                  ),
              ],

              onChanged: (value) {
                setState(() {
                  selectedGroupId = value == -1 ? null : value;
                });
              },
            ),

            const SizedBox(height: 16),

            const Text(
              'Expense Status',

              style: TextStyle(fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 8,

              runSpacing: 8,

              children: [
                for (final scope in ['All Expenses', 'Outstanding', 'Settled'])
                  ChoiceChip(
                    label: Text(scope),

                    selected: selectedScope == scope,

                    onSelected: (_) {
                      setState(() {
                        selectedScope = scope;
                      });
                    },
                  ),
              ],
            ),

            const SizedBox(height: 8),

            Align(
              alignment: Alignment.centerRight,

              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    currency = 'PKR';

                    selectedGroupId = null;

                    selectedScope = 'All Expenses';
                  });
                },

                icon: const Icon(Icons.restart_alt),

                label: const Text('Reset Filters'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= EMPTY STATE =================

  Widget emptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          children: [
            Icon(
              Icons.bar_chart_outlined,

              size: 65,

              color: Theme.of(context).colorScheme.outline,
            ),

            const SizedBox(height: 14),

            const Text(
              'No Expenses Found',

              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),

            const SizedBox(height: 8),

            const Text(
              'Try changing the selected currency, '
              'group or expense status.',

              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            OutlinedButton(
              onPressed: () {
                setState(() {
                  currency = 'PKR';

                  selectedGroupId = null;

                  selectedScope = 'All Expenses';
                });
              },

              child: const Text('Reset Filters'),
            ),

            TextButton(
              onPressed: () {
                context.push('/add');
              },

              child: const Text('Add New Expense'),
            ),
          ],
        ),
      ),
    );
  }

  // ================= GROUP PIE CHART =================

  Widget groupPieChart(List<Expense> expenses, List<ExpenseGroup> groups) {
    final totals = <int, int>{};

    for (final expense in expenses) {
      totals[expense.groupId] = (totals[expense.groupId] ?? 0) + expense.cents;
    }

    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = totals.values.fold<int>(0, (sum, value) => sum + value);

    if (total <= 0) {
      return const AppCard(
        title: 'No chart data',

        subtitle: 'Add expenses to see group statistics.',

        icon: Icons.pie_chart_outline,
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Group-wise Expenses',

              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            const Text(
              'Distribution of selected expenses '
              'across your groups.',
            ),

            const SizedBox(height: 20),

            SizedBox(
              height: 240,

              child: Stack(
                alignment: Alignment.center,

                children: [
                  PieChart(
                    PieChartData(
                      centerSpaceRadius: 65,

                      sectionsSpace: 3,

                      sections: [
                        for (int i = 0; i < entries.length; i++)
                          PieChartSectionData(
                            value: entries[i].value.toDouble(),

                            color: chartColor(i),

                            radius: 43,

                            showTitle: entries[i].value / total >= 0.08,

                            title: percentage(entries[i].value, total),

                            titleStyle: const TextStyle(
                              color: Colors.white,

                              fontSize: 11,

                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),

                  Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Text(
                        '${entries.length}',

                        style: const TextStyle(
                          fontSize: 27,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const Text('Groups'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            const Divider(),

            // ================= CHART LEGEND =================
            for (int i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),

                child: Row(
                  children: [
                    Container(
                      width: 15,

                      height: 15,

                      decoration: BoxDecoration(
                        color: chartColor(i),

                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(child: Text(groupName(entries[i].key, groups))),

                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,

                        children: [
                          Text(
                            displayMoney(entries[i].value),

                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          Text(
                            percentage(entries[i].value, total),

                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================= EXPENSE BAR CHART =================

  Widget expenseBarChart(List<Expense> expenses) {
    final sorted = [...expenses]..sort((a, b) => b.cents.compareTo(a.cents));

    final topExpenses = sorted.take(6).toList();

    if (topExpenses.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;

    final maxAmount = topExpenses.first.cents / 100;

    final maxY = maxAmount > 0 ? maxAmount * 1.2 : 1.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Expense Comparison',

              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            const Text(
              'Compare your six highest '
              'selected expenses.',
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 230,

              child: BarChart(
                BarChartData(
                  maxY: maxY,

                  minY: 0,

                  alignment: BarChartAlignment.spaceAround,

                  gridData: FlGridData(
                    show: true,

                    drawVerticalLine: false,

                    horizontalInterval: maxY / 4,
                  ),

                  borderData: FlBorderData(show: false),

                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),

                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),

                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: !hideAmounts,

                        reservedSize: 55,

                        interval: maxY / 4,

                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toStringAsFixed(0),

                            style: TextStyle(
                              fontSize: 10,

                              color: colors.onSurfaceVariant,
                            ),
                          );
                        },
                      ),
                    ),

                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,

                        reservedSize: 30,

                        interval: 1,

                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 || index >= topExpenses.length) {
                            return const SizedBox.shrink();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(top: 8),

                            child: Text(
                              '${index + 1}',

                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  barTouchData: BarTouchData(enabled: !hideAmounts),

                  barGroups: [
                    for (int i = 0; i < topExpenses.length; i++)
                      BarChartGroupData(
                        x: i,

                        barRods: [
                          BarChartRodData(
                            toY: topExpenses[i].cents / 100,

                            color: chartColor(i),

                            width: 24,

                            borderRadius: BorderRadius.circular(5),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Divider(),

            for (int i = 0; i < topExpenses.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,

                leading: CircleAvatar(
                  backgroundColor: chartColor(i),

                  child: Text(
                    '${i + 1}',

                    style: const TextStyle(color: Colors.white),
                  ),
                ),

                title: Text(
                  topExpenses[i].title,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,
                ),

                subtitle: Text(displayMoney(topExpenses[i].cents)),

                trailing: const Icon(Icons.chevron_right),

                onTap: () {
                  context.push('/detail/${topExpenses[i].id}');
                },
              ),
          ],
        ),
      ),
    );
  }

  // ================= FINANCIAL ROW =================

  Widget financialRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),

      child: Row(
        children: [
          Expanded(child: Text(label)),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
  }

  // ================= SETTLEMENT ANALYTICS =================

  Widget settlementCard(List<Expense> expenses, BalanceCalculator calculator) {
    final originalDebt = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.originalDebt(expense),
    );

    final outstanding = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.outstandingAmount(expense),
    );

    final approved = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalApproved(expense),
    );

    final pending = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalPending(expense),
    );

    final cleared = (originalDebt - outstanding).clamp(0, originalDebt).toInt();

    final progress = originalDebt == 0
        ? 1.0
        : (cleared / originalDebt).clamp(0.0, 1.0).toDouble();

    final settledCount = expenses.where(calculator.isFullySettled).length;

    final pendingCount = expenses.length - settledCount;

    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Settlement Progress',

              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 16),

            Center(
              child: SizedBox(
                width: 155,

                height: 155,

                child: Stack(
                  alignment: Alignment.center,

                  children: [
                    SizedBox(
                      width: 145,

                      height: 145,

                      child: CircularProgressIndicator(
                        value: progress,

                        strokeWidth: 12,

                        color: const Color(0xFF16A34A),

                        backgroundColor: colors.surfaceContainerHighest,
                      ),
                    ),

                    Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Text(
                          '${(progress * 100).toStringAsFixed(1)}%',

                          style: const TextStyle(
                            fontSize: 26,

                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const Text('Cleared'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            financialRow('Original shared debt', displayMoney(originalDebt)),

            financialRow(
              'Cleared shared debt',

              displayMoney(cleared),

              color: const Color(0xFF16A34A),
            ),

            financialRow(
              'Approved payments',

              displayMoney(approved),

              color: const Color(0xFF16A34A),
            ),

            financialRow(
              'Awaiting approval',

              displayMoney(pending),

              color: const Color(0xFFD97706),
            ),

            financialRow(
              'Outstanding debt',

              displayMoney(outstanding),

              color: colors.error,
            ),

            const Divider(height: 26),

            financialRow(
              'Fully settled expenses',

              '$settledCount',

              color: const Color(0xFF16A34A),
            ),

            financialRow(
              'Unsettled expenses',

              '$pendingCount',

              color: const Color(0xFFD97706),
            ),

            const SizedBox(height: 12),

            const Text(
              'Cleared debt includes approved payments '
              'and manually settled expenses. '
              'Pending payments do not reduce debt.',

              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // ================= PERSONAL EXPENSE ANALYTICS =================

  Widget personalAnalytics(
    List<Expense> expenses,
    String userName,
    BalanceCalculator calculator,
  ) {
    final personalShare = expenses.fold<int>(
      0,
      (sum, expense) => sum + expense.shareFor(userName),
    );

    final paidExpenses = expenses
        .where((expense) => expense.payer == userName)
        .toList();

    final totalPaid = paidExpenses.fold<int>(
      0,
      (sum, expense) => sum + expense.cents,
    );

    final totalOwe = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.remainingShare(expense, userName),
    );

    final totalOwed = paidExpenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.outstandingAmount(expense),
    );

    final netBalance = totalOwed - totalOwe;

    final approvedSent = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.approvedAmount(expense, userName),
    );

    final pendingSent = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.pendingAmount(expense, userName),
    );

    final approvedReceived = paidExpenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalApproved(expense),
    );

    final pendingReceived = paidExpenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalPending(expense),
    );

    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const SectionTitle(title: 'Personal Analytics'),

        statisticsGrid([
          statisticCard(
            title: 'Your Expense Share',

            value: displayMoney(personalShare),

            icon: Icons.person_outline,

            color: const Color(0xFF245B91),

            subtitle: 'Your allocated expense cost',
          ),

          statisticCard(
            title: 'You Paid Initially',

            value: displayMoney(totalPaid),

            icon: Icons.payments_outlined,

            color: const Color(0xFF0891B2),

            subtitle: 'Full expenses paid by you',
          ),

          statisticCard(
            title: 'You Owe',

            value: displayMoney(totalOwe),

            icon: Icons.north_east,

            color: colors.error,

            subtitle: 'Remaining debt to others',
          ),

          statisticCard(
            title: 'You Are Owed',

            value: displayMoney(totalOwed),

            icon: Icons.south_west,

            color: const Color(0xFF16A34A),

            subtitle: 'Remaining receivables',
          ),
        ]),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Net Balance',

                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),

                const SizedBox(height: 8),

                Text(
                  displayMoney(netBalance),

                  style: TextStyle(
                    fontSize: 28,

                    fontWeight: FontWeight.bold,

                    color: netBalance >= 0
                        ? const Color(0xFF16A34A)
                        : colors.error,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  netBalance > 0
                      ? 'You are owed more than you owe.'
                      : netBalance < 0
                      ? 'You owe more than you are owed.'
                      : 'Your net balance is zero.',
                ),

                const Divider(height: 30),

                financialRow(
                  'Approved payments sent',

                  displayMoney(approvedSent),

                  color: const Color(0xFF16A34A),
                ),

                financialRow(
                  'Pending payments sent',

                  displayMoney(pendingSent),

                  color: const Color(0xFFD97706),
                ),

                financialRow(
                  'Approved payments received',

                  displayMoney(approvedReceived),

                  color: const Color(0xFF16A34A),
                ),

                financialRow(
                  'Pending payments received',

                  displayMoney(pendingReceived),

                  color: const Color(0xFFD97706),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,

                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.push('/payment-history');
                    },

                    icon: const Icon(Icons.history),

                    label: const Text('View Payment History'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ================= SPLIT METHOD ANALYTICS =================

  Widget splitMethodCard(List<Expense> expenses) {
    final counts = <String, int>{};

    for (final expense in expenses) {
      counts[expense.splitType] = (counts[expense.splitType] ?? 0) + 1;
    }

    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Splitting Methods',

              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 16),

            for (final method in ['Equal', 'Custom', 'Percentage']) ...[
              Row(
                children: [
                  Expanded(child: Text(method)),

                  Text(
                    '${counts[method] ?? 0} expenses',

                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              LinearProgressIndicator(
                value: expenses.isEmpty
                    ? 0
                    : (counts[method] ?? 0) / expenses.length,

                minHeight: 9,

                borderRadius: BorderRadius.circular(8),

                color: method == 'Equal'
                    ? const Color(0xFF245B91)
                    : method == 'Custom'
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF8B5CF6),

                backgroundColor: colors.surfaceContainerHighest,
              ),

              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }

  // ================= HIGHEST EXPENSES =================

  Widget highestExpenses(
    List<Expense> expenses,
    List<ExpenseGroup> groups,
    BalanceCalculator calculator,
  ) {
    final sorted = [...expenses]..sort((a, b) => b.cents.compareTo(a.cents));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const SectionTitle(title: 'Highest Expenses'),

        for (final expense in sorted.take(5))
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(
                  calculator.isFullySettled(expense)
                      ? Icons.check_circle_outline
                      : Icons.receipt_long_outlined,
                ),
              ),

              title: Text(expense.title),

              subtitle: Text(
                '${groupName(expense.groupId, groups)}'
                '\nPaid by ${expense.payer}',
              ),

              isThreeLine: true,

              trailing: Text(
                displayMoney(expense.cents),

                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              onTap: () {
                context.push('/detail/${expense.id}');
              },
            ),
          ),
      ],
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final allExpenses = ref.watch(expensesProvider);

    final allGroups = ref.watch(groupsProvider);

    final calculator = ref.watch(balanceCalculatorProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Expense Analytics')),

        body: ScreenBody(
          children: [
            const SizedBox(height: 40),

            const Icon(Icons.lock_outline, size: 60),

            const SizedBox(height: 16),

            const Center(child: Text('Please log in to view analytics')),

            PrimaryButton(
              label: 'Go to Login',

              onPressed: () {
                context.go('/');
              },
            ),
          ],
        ),
      );
    }

    // ================= USER GROUPS =================

    final groups = allGroups
        .where(
          (group) =>
              group.createdBy == user.memberKey || group.people.contains(user.memberKey),
        )
        .toList();

    final groupIds = groups.map((group) => group.id).toSet();

    // Include expenses in the user's current groups
    // and historical expenses involving the user.

    final accessibleExpenses = allExpenses
        .where(
          (expense) =>
              groupIds.contains(expense.groupId) ||
              expense.payer == user.memberKey ||
              expense.people.contains(user.memberKey),
        )
        .toList();

    final historicalGroupIds = accessibleExpenses
        .map((expense) => expense.groupId)
        .toSet();

    final filterGroups = allGroups
        .where(
          (group) =>
              groupIds.contains(group.id) ||
              historicalGroupIds.contains(group.id),
        )
        .toList();

    final currencies = <String>{
      'PKR',
      'USD',
      'EUR',
      'GBP',
      'AED',
      'SAR',

      ...accessibleExpenses.map((expense) => expense.currency),
    }.toList();

    // ================= APPLY FILTERS =================

    final expenses = accessibleExpenses.where((expense) {
      if (expense.currency != currency) {
        return false;
      }

      if (selectedGroupId != null && expense.groupId != selectedGroupId) {
        return false;
      }

      final settled = calculator.isFullySettled(expense);

      if (selectedScope == 'Outstanding' && settled) {
        return false;
      }

      if (selectedScope == 'Settled' && !settled) {
        return false;
      }

      return true;
    }).toList();

    // ================= CALCULATE TOTALS =================

    final total = expenses.fold<int>(0, (sum, expense) => sum + expense.cents);

    final outstanding = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.outstandingAmount(expense),
    );

    final approved = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalApproved(expense),
    );

    final pending = expenses.fold<int>(
      0,
      (sum, expense) => sum + calculator.totalPending(expense),
    );

    final average = expenses.isEmpty ? 0 : total ~/ expenses.length;

    final groupCount = expenses
        .map((expense) => expense.groupId)
        .toSet()
        .length;

    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Analytics'),

        actions: [
          IconButton(
            tooltip: 'Reset analytics filters',

            onPressed: () {
              setState(() {
                currency = 'PKR';

                selectedGroupId = null;

                selectedScope = 'All Expenses';
              });
            },

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: ScreenBody(
        children: [
          // ================= HEADER =================

          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,

                  backgroundColor: colors.primaryContainer,

                  child: Icon(
                    Icons.insights,

                    size: 42,

                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  'Financial Overview',

                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Understand your shared expenses '
                  'and payment activity.',

                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ================= FILTERS =================
          filtersCard(currencies, filterGroups),

          const SizedBox(height: 20),

          overviewCard(
            total: total,

            expenseCount: expenses.length,

            groupCount: groupCount,
          ),

          const SizedBox(height: 20),

          if (expenses.isEmpty)
            emptyState()
          else ...[
            // ================= GROUP STATISTICS =================

            const SectionTitle(title: 'Expense Statistics'),

            statisticsGrid([
              statisticCard(
                title: 'Average Expense',

                value: displayMoney(average),

                icon: Icons.calculate_outlined,

                color: const Color(0xFF245B91),
              ),

              statisticCard(
                title: 'Outstanding Debt',

                value: displayMoney(outstanding),

                icon: Icons.pending_actions,

                color: colors.error,
              ),

              statisticCard(
                title: 'Approved Payments',

                value: displayMoney(approved),

                icon: Icons.check_circle_outline,

                color: const Color(0xFF16A34A),
              ),

              statisticCard(
                title: 'Pending Payments',

                value: displayMoney(pending),

                icon: Icons.schedule,

                color: const Color(0xFFD97706),
              ),
            ]),

            const SizedBox(height: 24),

            // ================= PERSONAL ANALYTICS =================
            personalAnalytics(expenses, user.memberKey, calculator),

            const SizedBox(height: 24),

            // ================= CHARTS =================
            const SectionTitle(title: 'Expense Visualization'),

            groupPieChart(expenses, allGroups),

            const SizedBox(height: 16),

            expenseBarChart(expenses),

            const SizedBox(height: 24),

            // ================= SETTLEMENT =================
            const SectionTitle(title: 'Payment Analytics'),

            settlementCard(expenses, calculator),

            const SizedBox(height: 24),

            // ================= SPLIT ANALYTICS =================
            splitMethodCard(expenses),

            const SizedBox(height: 24),

            // ================= HIGHEST EXPENSES =================
            highestExpenses(expenses, allGroups, calculator),
          ],

          const SizedBox(height: 20),

          // ================= INFORMATION =================
          const AppCard(
            title: 'Analytics Information',

            subtitle:
                'Statistics are calculated from your '
                'current expenses and payment records. '
                'Different currencies are analyzed '
                'separately. Payment approvals update '
                'outstanding balances automatically.',

            icon: Icons.info_outline,
          ),

          const SizedBox(height: 12),

          const AppCard(
            title: 'Development Mode',

            subtitle:
                'Analytics use synced cloud expenses. '
                'Shared payment records update balances; additional account '
                'protections and full security testing remain.',

            icon: Icons.cloud_outlined,
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
