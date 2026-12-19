
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/expense.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';
import '../widgets/bottom_nav.dart';

// ================= DEBT MODEL =================

class DebtItem {
  final String person;
  final int groupId;
  final String groupName;
  final String currency;
  final int cents;
  final bool youOwe;
  final List<int> expenseIds;

  const DebtItem({
    required this.person,
    required this.groupId,
    required this.groupName,
    required this.currency,
    required this.cents,
    required this.youOwe,
    required this.expenseIds,
  });
}

// ================= BALANCES SCREEN =================

class BalancesScreen extends ConsumerStatefulWidget {
  const BalancesScreen({super.key});

  @override
  ConsumerState<BalancesScreen> createState() =>
      _BalancesScreenState();
}

class _BalancesScreenState
    extends ConsumerState<BalancesScreen> {

  String currency = 'PKR';
  String selectedTab = 'All';
  String search = '';

  bool hideBalance = false;

  // ================= HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  String displayMoney(int cents) {
    return hideBalance ? '••••••' : money(cents);
  }

  String initials(String name) {
    if (name.trim().isEmpty) return '?';

    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'
          .toUpperCase();
    }

    return parts.first[0].toUpperCase();
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // ================= PAYMENT-AWARE DEBTS =================

  List<DebtItem> calculateDebts(
    BalanceCalculator calculator,
    List<ExpenseGroup> groups,
    String userName,
  ) {
    final result = <DebtItem>[];

    if (userName.isEmpty) return result;

    // Get outstanding debts after approved payments

    final outstandingDebts = calculator.debtsFor(
      userName,
    );

    for (final debt in outstandingDebts) {
      final youOwe = debt.sender == userName;

      final person = youOwe
          ? debt.receiver
          : debt.sender;

      final group = groups
          .where((g) => g.id == debt.groupId)
          .firstOrNull;

      final index = result.indexWhere(
        (d) =>
            d.person == person &&
            d.groupId == debt.groupId &&
            d.currency == debt.currency &&
            d.youOwe == youOwe,
      );

      // Combine outstanding debts for the same
      // person, group, currency and direction.

      if (index >= 0) {
        final old = result[index];

        result[index] = DebtItem(
          person: person,

          groupId: debt.groupId,

          groupName: old.groupName,

          currency: debt.currency,

          cents: old.cents + debt.cents,

          youOwe: youOwe,

          expenseIds: [
            ...old.expenseIds,
            if (!old.expenseIds.contains(debt.expenseId))
              debt.expenseId,
          ],
        );
      } else {
        result.add(
          DebtItem(
            person: person,

            groupId: debt.groupId,

            groupName: group?.name ?? 'Unknown Group',

            currency: debt.currency,

            cents: debt.cents,

            youOwe: youOwe,

            expenseIds: [debt.expenseId],
          ),
        );
      }
    }

    result.sort(
      (a, b) => b.cents.compareTo(a.cents),
    );

    return result;
  }

  // ================= COPY SUMMARY =================

  Future<void> copySummary(
    List<DebtItem> debts,
    String userName,
  ) async {
    if (hideBalance) {
      message('Show your balances before copying them');
      return;
    }

    final lines = <String>[
      'Expense Splitter - Balance Summary',
      'User: $userName',
      '',
      'Outstanding balances after approved payments',
      '',
    ];

    if (debts.isEmpty) {
      lines.add('No outstanding balances.');
    }

    for (final debt in debts) {
      lines.add(
        debt.youOwe
            ? 'You owe ${debt.person}: '
                '${debt.currency} ${money(debt.cents)} '
                '(${debt.groupName})'
            : '${debt.person} owes you: '
                '${debt.currency} ${money(debt.cents)} '
                '(${debt.groupName})',
      );
    }

    await Clipboard.setData(
      ClipboardData(text: lines.join('\n')),
    );

    if (!mounted) return;

    message('Balance summary copied');
  }

  // ================= PAYMENT SUMMARY ROW =================

  Widget paymentRow(
    String label,
    String value, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),

      child: Row(
        children: [
          Expanded(
            child: Text(
              label,

              style: const TextStyle(
                fontSize: 13,
              ),
            ),
          ),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= RELATED EXPENSE CARD =================

  Widget relatedExpenseCard(
    BuildContext sheetContext,
    Expense expense,
    String person,
    bool youOwe,
    BalanceCalculator calculator,
    bool settlementMode,
  ) {
    final colors = Theme.of(sheetContext).colorScheme;

    final originalShare = expense.shareFor(person);

    final approved = calculator.approvedAmount(
      expense,
      person,
    );

    final pending = calculator.pendingAmount(
      expense,
      person,
    );

    final remaining = calculator.remainingShare(
      expense,
      person,
    );

    final available = calculator.availableToPay(
      expense,
      person,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,

                  child: Icon(
                    Icons.receipt_long_outlined,

                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        expense.title,

                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        '${expense.splitType} Split',
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'View Expense',

                  onPressed: () {
                    Navigator.pop(
                      sheetContext,
                      expense.id,
                    );
                  },

                  icon: const Icon(
                    Icons.chevron_right,
                  ),
                ),
              ],
            ),

            const Divider(),

            paymentRow(
              'Original share',

              '${expense.currency} '
              '${displayMoney(originalShare)}',
            ),

            paymentRow(
              'Approved payments',

              '${expense.currency} '
              '${displayMoney(approved)}',

              color: const Color(0xFF16A34A),
            ),

            paymentRow(
              'Awaiting approval',

              '${expense.currency} '
              '${displayMoney(pending)}',

              color: const Color(0xFFD97706),
            ),

            paymentRow(
              'Remaining debt',

              '${expense.currency} '
              '${displayMoney(remaining)}',

              color: remaining == 0
                  ? const Color(0xFF16A34A)
                  : colors.error,
            ),

            if (youOwe)
              paymentRow(
                'Available to pay',

                '${expense.currency} '
                '${displayMoney(available)}',
              ),

            if (youOwe && settlementMode) ...[
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,

                child: FilledButton.icon(
                  onPressed: available > 0
                      ? () {
                          Navigator.pop(
                            sheetContext,
                            expense.id,
                          );
                        }
                      : null,

                  icon: const Icon(
                    Icons.payments_outlined,
                  ),

                  label: Text(
                    available > 0
                        ? 'Continue to Expense'
                        : 'Awaiting Approval',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= VIEW DEBT DETAILS =================

  Future<void> showDebtDetails(
    DebtItem debt, {
    bool settlementMode = false,
  }) async {
    final userName =
        ref.read(appUserProvider)?.memberKey ?? '';

    if (userName.isEmpty) {
      message('Please log in first');
      return;
    }

    final selectedExpense =
        await showModalBottomSheet<int>(
      context: context,

      isScrollControlled: true,

      showDragHandle: true,

      builder: (sheetContext) {
        // Consumer keeps the sheet updated if
        // payment records change while it is open.

        return Consumer(
          builder: (context, sheetRef, child) {
            final calculator = sheetRef.watch(
              balanceCalculatorProvider,
            );

            final expenses = sheetRef.watch(
              expensesProvider,
            );

            final person = debt.youOwe
                ? userName
                : debt.person;

            final related = expenses.where((e) {
              if (!debt.expenseIds.contains(e.id)) {
                return false;
              }

              if (e.groupId != debt.groupId ||
                  e.currency != debt.currency) {
                return false;
              }

              if (debt.youOwe &&
                  e.payer != debt.person) {
                return false;
              }

              if (!debt.youOwe &&
                  e.payer != userName) {
                return false;
              }

              return calculator.remainingShare(
                e,
                person,
              ) > 0;
            }).toList();

            final remainingTotal = related.fold<int>(
              0,
              (sum, expense) =>
                  sum + calculator.remainingShare(
                    expense,
                    person,
                  ),
            );

            final pendingTotal = related.fold<int>(
              0,
              (sum, expense) =>
                  sum + calculator.pendingAmount(
                    expense,
                    person,
                  ),
            );

            final availableTotal = related.fold<int>(
              0,
              (sum, expense) =>
                  sum + calculator.availableToPay(
                    expense,
                    person,
                  ),
            );

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),

                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 34,

                          child: Text(
                            initials(debt.person),

                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Center(
                        child: Text(
                          debt.person,

                          style: Theme.of(context)
                              .textTheme.headlineSmall,
                        ),
                      ),

                      Center(
                        child: Text(debt.groupName),
                      ),

                      const SizedBox(height: 16),

                      Center(
                        child: Text(
                          debt.youOwe
                              ? 'You still owe'
                              : 'Still owes you',
                        ),
                      ),

                      const SizedBox(height: 6),

                      Center(
                        child: Text(
                          '${debt.currency} '
                          '${displayMoney(remainingTotal)}',

                          style: TextStyle(
                            fontSize: 28,

                            fontWeight: FontWeight.bold,

                            color: debt.youOwe
                                ? Theme.of(context)
                                    .colorScheme.error
                                : const Color(0xFF16A34A),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      paymentRow(
                        'Awaiting approval',

                        '${debt.currency} '
                        '${displayMoney(pendingTotal)}',

                        color: const Color(0xFFD97706),
                      ),

                      if (debt.youOwe)
                        paymentRow(
                          'Available to pay',

                          '${debt.currency} '
                          '${displayMoney(availableTotal)}',
                        ),

                      const SizedBox(height: 20),

                      SectionTitle(
                        title: settlementMode
                            ? 'Choose an Expense'
                            : 'Related Expenses',
                      ),

                      if (settlementMode)
                        const Text(
                          'Select an expense to continue '
                          'to its individual settlement details.',
                        ),

                      if (related.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),

                          child: Center(
                            child: Text(
                              'No remaining debts',
                            ),
                          ),
                        ),

                      for (final expense in related)
                        relatedExpenseCard(
                          sheetContext,

                          expense,

                          person,

                          debt.youOwe,

                          calculator,

                          settlementMode,
                        ),

                      const SizedBox(height: 16),

                      if (debt.youOwe &&
                          availableTotal == 0 &&
                          remainingTotal > 0)
                        const Center(
                          child: Text(
                            'Your submitted payments are '
                            'awaiting recipient approval.',

                            textAlign: TextAlign.center,
                          ),
                        ),

                      const SizedBox(height: 8),

                      const Text(
                        'Only approved payments reduce '
                        'outstanding balances. Pending payments '
                        'remain part of the outstanding debt.',
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || selectedExpense == null) return;

    context.push('/detail/$selectedExpense');
  }

  // ================= BALANCE SUMMARY CARD =================

  Widget balanceCard(
    PersonalBalance balance,
    List<String> currencies,
    String activeCurrency,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF12365B),
            Color(0xFF245B91),
          ],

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
                  'Your Net Balance',

                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ),

              IconButton(
                tooltip: hideBalance
                    ? 'Show balance'
                    : 'Hide balance',

                icon: Icon(
                  hideBalance
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: Colors.white,
                ),

                onPressed: () {
                  setState(() {
                    hideBalance = !hideBalance;
                  });
                },
              ),

              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: activeCurrency,

                  dropdownColor:
                      const Color(0xFF245B91),

                  iconEnabledColor: Colors.white,

                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),

                  items: currencies.map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    ),
                  ).toList(),

                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        currency = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            '$activeCurrency ${displayMoney(balance.net)}',

            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            hideBalance
                ? 'Balance hidden'
                : balance.net > 0
                    ? 'You are owed money overall'
                    : balance.net < 0
                        ? 'You owe money overall'
                        : 'Your net balance is clear',

            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 16),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.arrow_upward,
                          color: Color(0xFFFFB4AB),
                          size: 18,
                        ),

                        SizedBox(width: 4),

                        Text(
                          'You owe',

                          style: TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      displayMoney(balance.owe),

                      style: const TextStyle(
                        color: Color(0xFFFFB4AB),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 1,
                height: 45,
                color: Colors.white30,
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.arrow_downward,
                          color: Color(0xFF86EFAC),
                          size: 18,
                        ),

                        SizedBox(width: 4),

                        Text(
                          'You are owed',

                          style: TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      displayMoney(balance.owed),

                      style: const TextStyle(
                        color: Color(0xFF86EFAC),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Balances reflect approved payments only.',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ================= STATISTICS CARD =================

  Widget statisticCard(
    IconData icon,
    Color color,
    String title,
    int count,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 28,
            ),

            const SizedBox(height: 8),

            Text(
              '$count',

              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              title,

              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ================= DEBT CARD =================

  Widget debtCard(
    DebtItem debt,
    BalanceCalculator calculator,
    List<Expense> expenses,
    String userName,
  ) {
    final colors = Theme.of(context).colorScheme;

    final amountColor = debt.youOwe
        ? colors.error
        : const Color(0xFF16A34A);

    final person = debt.youOwe
        ? userName
        : debt.person;

    final related = expenses.where(
      (e) => debt.expenseIds.contains(e.id),
    );

    final pending = related.fold<int>(
      0,
      (sum, expense) =>
          sum + calculator.pendingAmount(
            expense,
            person,
          ),
    );

    final available = related.fold<int>(
      0,
      (sum, expense) =>
          sum + calculator.availableToPay(
            expense,
            person,
          ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 25,

                  backgroundColor:
                      colors.primaryContainer,

                  child: Text(
                    initials(debt.person),

                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        debt.person,

                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(debt.groupName),

                      Text(
                        '${debt.expenseIds.length} expense(s)',

                        style: Theme.of(context)
                            .textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                Flexible(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.end,

                    children: [
                      Text(
                        '${debt.currency} '
                        '${displayMoney(debt.cents)}',

                        textAlign: TextAlign.end,

                        style: TextStyle(
                          color: amountColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        debt.youOwe
                            ? 'You owe'
                            : 'Owes you',

                        style: TextStyle(
                          color: amountColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (pending > 0) ...[
              const SizedBox(height: 12),

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Row(
                  children: [
                    Icon(
                      Icons.schedule,

                      color: colors.onTertiaryContainer,

                      size: 20,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        '${debt.currency} '
                        '${displayMoney(pending)} '
                        'awaiting approval',

                        style: TextStyle(
                          color: colors.onTertiaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        showDebtDetails(debt),

                    icon: const Icon(
                      Icons.info_outline,
                    ),

                    label: const Text('View Details'),
                  ),
                ),

                if (debt.youOwe) ...[
                  const SizedBox(width: 8),

                  Expanded(
                    child: FilledButton.icon(
                      onPressed: available > 0
                          ? () => showDebtDetails(
                                debt,

                                settlementMode: true,
                              )
                          : null,

                      icon: const Icon(
                        Icons.payments_outlined,
                      ),

                      label: Text(
                        available > 0
                            ? 'Settle Up'
                            : 'Pending',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final expenses = ref.watch(expensesProvider);

    final groups = ref.watch(groupsProvider);

    // NEW: Watch payment-aware calculations

    final calculator = ref.watch(
      balanceCalculatorProvider,
    );

    final userName = user?.memberKey ?? '';

    final colors = Theme.of(context).colorScheme;

    // Calculate balances after approved payments

    final personal = user == null
        ? <String, PersonalBalance>{}
        : calculator.personalBalances(userName);

    // Calculate outstanding individual debts

    final allDebts = calculateDebts(
      calculator,
      groups,
      userName,
    );

    // Preserve currencies even when debts are cleared

    final currencies = <String>{
      'PKR',
      ...personal.keys,
      ...allDebts.map((d) => d.currency),
    }.toList();

    final activeCurrency = currencies.contains(currency)
        ? currency
        : 'PKR';

    final balance =
        personal[activeCurrency] ??
        const PersonalBalance();

    final currencyDebts = allDebts.where(
      (d) => d.currency == activeCurrency,
    ).toList();

    // Search and filter outstanding debts

    final visibleDebts = currencyDebts.where((debt) {
      final matchesTab =
          selectedTab == 'All' ||
          (selectedTab == 'You Owe' && debt.youOwe) ||
          (selectedTab == 'You Receive' && !debt.youOwe);

      final query = search.trim().toLowerCase();

      final matchesSearch =
          debt.person.toLowerCase().contains(query) ||
          debt.groupName.toLowerCase().contains(query);

      return matchesTab && matchesSearch;
    }).toList();

    final oweCount = currencyDebts.where(
      (d) => d.youOwe,
    ).length;

    final receiveCount = currencyDebts.where(
      (d) => !d.youOwe,
    ).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Balances'),

        actions: [
          IconButton(
            tooltip: 'Copy Balance Summary',

            icon: const Icon(Icons.copy_outlined),

            onPressed: user == null || hideBalance
                ? null
                : () => copySummary(
                      allDebts,
                      userName,
                    ),
          ),
        ],
      ),

      bottomNavigationBar: const BottomNav(index: 2),

      body: ScreenBody(
        children: [

          // ================= HEADER =================

          Text(
            'Your Financial Overview',

            style: Theme.of(context)
                .textTheme.headlineSmall
                ?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          Text(
            'Track your shared expenses and payments.',

            style: Theme.of(context)
                .textTheme.bodyMedium,
          ),

          const SizedBox(height: 16),

          // ================= BALANCE CARD =================

          balanceCard(
            balance,
            currencies,
            activeCurrency,
          ),

          const SizedBox(height: 16),

          // ================= QUICK STATISTICS =================

          Row(
            children: [
              Expanded(
                child: statisticCard(
                  Icons.arrow_upward,

                  colors.error,

                  'Outgoing balances',

                  oweCount,
                ),
              ),

              Expanded(
                child: statisticCard(
                  Icons.arrow_downward,

                  const Color(0xFF16A34A),

                  'Incoming balances',

                  receiveCount,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ================= SEARCH =================

          const SectionTitle(
            title: 'Outstanding Balances',
          ),

          TextField(
            decoration: InputDecoration(
              hintText: 'Search person or group...',

              prefixIcon: const Icon(Icons.search),

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),

            onChanged: (value) {
              setState(() {
                search = value;
              });
            },
          ),

          const SizedBox(height: 12),

          // ================= FILTER TABS =================

          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              for (final tab in [
                'All',
                'You Owe',
                'You Receive',
              ])
                ChoiceChip(
                  label: Text(tab),

                  selected: selectedTab == tab,

                  onSelected: (_) {
                    setState(() {
                      selectedTab = tab;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 12),

          // ================= EMPTY STATE =================

          if (visibleDebts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),

              child: Column(
                children: [
                  Icon(
                    currencyDebts.isEmpty
                        ? Icons.check_circle_outline
                        : Icons.search_off,

                    size: 60,

                    color: currencyDebts.isEmpty
                        ? const Color(0xFF16A34A)
                        : colors.outline,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    user == null
                        ? 'Please log in'
                        : currencyDebts.isEmpty
                            ? 'No outstanding balances'
                            : 'No matching balances',

                    style: Theme.of(context)
                        .textTheme.titleLarge,
                  ),

                  const SizedBox(height: 6),

                  Text(
                    user == null
                        ? 'Log in to view your balances.'
                        : currencyDebts.isEmpty
                            ? 'You have no outstanding debts '
                                'in this currency.'
                            : 'Try changing your filters.',

                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          // ================= DEBT LIST =================

          for (final debt in visibleDebts)
            debtCard(
              debt,

              calculator,

              expenses,

              userName,
            ),

          const SizedBox(height: 20),

          // ================= COPY SUMMARY =================

          PrimaryButton(
            label: 'Copy Balance Summary',

            onPressed: () {
              if (user == null) {
                message('Please log in first');
                return;
              }

              copySummary(
                allDebts,
                userName,
              );
            },
          ),

          const SizedBox(height: 12),

          const Center(
            child: Text(
              'Balances are calculated from recorded '
              'expenses and approved payments. '
              'Payment approval is not independent '
              'verification of a real money transfer.',

              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
