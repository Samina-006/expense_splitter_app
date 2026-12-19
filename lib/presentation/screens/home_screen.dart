import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/balance_calculator.dart';
import '../../data/payment_provider.dart';
import '../../app/spacing.dart';

import '../widgets/screen_body.dart';
import '../widgets/section_title.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/expense_tile.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String query = '';
  String filter = 'All';
  bool hideBalance = false;

  // ================= HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  String displayMoney(int cents) {
    return hideBalance ? '••••••' : money(cents);
  }

  void comingSoon(String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature will be available soon.')));
  }

  // ================= QUICK ACTION =================

  Widget quickAction(IconData icon, String label, VoidCallback action) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(16),

      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),

        child: Column(
          children: [
            Container(
              height: 52,
              width: 52,

              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),

              child: Icon(icon, color: colors.onPrimaryContainer, size: 26),
            ),

            const SizedBox(height: 8),

            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  // ================= NOTIFICATION BUTTON =================

  Widget notificationButton(int pendingCount) {
    return IconButton(
      tooltip: pendingCount > 0
          ? '$pendingCount pending payment requests'
          : 'Payment Approvals',

      onPressed: () {
        context.push('/payment-approvals');
      },

      icon: Badge(
        isLabelVisible: pendingCount > 0,

        label: Text(pendingCount > 99 ? '99+' : '$pendingCount'),

        backgroundColor: Colors.red,
        textColor: Colors.white,

        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }

  // ================= PAYMENT HISTORY BUTTON =================

  Widget paymentHistoryButton() {
    return IconButton(
      tooltip: 'Payment History',

      icon: const Icon(Icons.history),

      onPressed: () {
        context.push('/payment-history');
      },
    );
  }

  // ================= PENDING PAYMENT CARD =================

  Widget pendingPaymentCard(int pendingCount) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.tertiaryContainer,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),

      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),

        leading: CircleAvatar(
          radius: 25,

          backgroundColor: colors.onTertiaryContainer.withValues(alpha: 0.10),

          child: Icon(
            Icons.notifications_active_outlined,
            color: colors.onTertiaryContainer,
            size: 26,
          ),
        ),

        title: Text(
          'Pending Payment Requests',

          style: TextStyle(
            color: colors.onTertiaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Text(
          pendingCount == 1
              ? '1 payment awaiting your approval'
              : '$pendingCount payments awaiting your approval',

          style: TextStyle(color: colors.onTertiaryContainer),
        ),

        trailing: Icon(Icons.chevron_right, color: colors.onTertiaryContainer),

        onTap: () {
          context.push('/payment-approvals');
        },
      ),
    );
  }

  // ================= PAYMENT APPROVAL SHORTCUT =================

  Widget paymentApprovalCard(int pendingCount) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        leading: CircleAvatar(
          radius: 24,

          backgroundColor: colors.primaryContainer,

          child: Icon(
            Icons.fact_check_outlined,
            color: colors.onPrimaryContainer,
          ),
        ),

        title: const Text(
          'Payment Approvals',

          style: TextStyle(fontWeight: FontWeight.w600),
        ),

        subtitle: Text(
          pendingCount > 0
              ? '$pendingCount pending payment request(s)'
              : 'Review your received payments',
        ),

        trailing: const Icon(Icons.chevron_right),

        onTap: () {
          context.push('/payment-approvals');
        },
      ),
    );
  }

  // ================= PAYMENT HISTORY SHORTCUT =================

  Widget paymentHistoryCard(int paymentCount) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        leading: CircleAvatar(
          radius: 24,

          backgroundColor: colors.primaryContainer,

          child: Icon(Icons.history, color: colors.onPrimaryContainer),
        ),

        title: const Text(
          'Payment History',

          style: TextStyle(fontWeight: FontWeight.w600),
        ),

        subtitle: Text(
          paymentCount == 0
              ? 'Track sent and received payments'
              : '$paymentCount payment record(s)',
        ),

        trailing: const Icon(Icons.chevron_right),

        onTap: () {
          context.push('/payment-history');
        },
      ),
    );
  }

  // ================= BALANCE CARD =================

  Widget balanceCard(String currency, int net, int owe, int owed) {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF12365B), Color(0xFF245B91)],

          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(24),

        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12365B).withValues(alpha: 0.18),

            blurRadius: 18,

            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your Net Balance',

                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),

              IconButton(
                tooltip: hideBalance ? 'Show balance' : 'Hide balance',

                onPressed: () {
                  setState(() {
                    hideBalance = !hideBalance;
                  });
                },

                icon: Icon(
                  hideBalance
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: Colors.white,
                ),
              ),
            ],
          ),

          Text(
            '$currency ${displayMoney(net)}',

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
                : net > 0
                ? 'You are owed money overall'
                : net < 0
                ? 'You owe money overall'
                : 'Your net balance is clear',

            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),

          const SizedBox(height: 16),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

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

                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      displayMoney(owe),

                      style: const TextStyle(
                        color: Color(0xFFFFB4AB),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Container(height: 45, width: 1, color: Colors.white30),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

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

                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      displayMoney(owed),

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
        ],
      ),
    );
  }

  // ================= HOME SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    final cloudStatus = ref.watch(cloudRecordsStatusProvider);

    final userName = user?.name ?? 'Guest';

    final groups = ref.watch(groupsProvider);

    final all = ref.watch(expensesProvider);

    final colors = Theme.of(context).colorScheme;

    final textTheme = Theme.of(context).textTheme;

    // ================= BALANCE CALCULATOR =================

    final calculator = ref.watch(balanceCalculatorProvider);

    // ================= LIVE PAYMENT DATA =================

    final payments = ref.watch(paymentsProvider);

    // Payments awaiting approval by the current user

    final pendingCount = user == null
        ? 0
        : payments
              .where(
                (payment) => payment.receiver == user.memberKey && payment.isPending,
              )
              .length;

    // All payments involving the current user

    final paymentCount = user == null
        ? 0
        : payments
              .where(
                (payment) =>
                    payment.sender == user.memberKey ||
                    payment.receiver == user.memberKey,
              )
              .length;

    // Calculate balances using approved payments

    final personal = user == null
        ? <String, PersonalBalance>{}
        : calculator.personalBalances(user.memberKey);

    // ================= AVAILABLE CURRENCIES =================

    final currencies = <String>{'PKR', ...all.map((e) => e.currency)};

    // ================= SEARCH AND FILTER =================

    final items = all.where((e) {
      final search = query.trim().toLowerCase();

      final groupName =
          groups.where((g) => g.id == e.groupId).firstOrNull?.name ?? '';

      final matchesSearch =
          e.title.toLowerCase().contains(search) ||
          e.payer.toLowerCase().contains(search) ||
          groupName.toLowerCase().contains(search);

      // Automatically detect fully settled expenses

      final isSettled = calculator.isFullySettled(e);

      final matchesFilter =
          filter == 'All' ||
          (filter == 'Pending' && !isSettled) ||
          (filter == 'Settled' && isSettled);

      return matchesSearch && matchesFilter;
    }).toList()..sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));

    // ================= SCAFFOLD =================

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Splitter'),

        actions: [
          IconButton(
            tooltip: 'Expense Analytics',
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () {
              context.push('/analytics');
            },
          ),
          // NEW: Payment History icon

          if (user != null) paymentHistoryButton(),

          // Existing working notification bell
          if (user != null) notificationButton(pendingCount),

          const SizedBox(width: 8),
        ],
      ),

      bottomNavigationBar: const BottomNav(index: 0),

      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Expense',

        onPressed: () => context.push('/add'),

        child: const Icon(Icons.add),
      ),

      body: ScreenBody(
        wide: true,

        children: [
          if (cloudStatus != null)
            Card(child: ListTile(leading: const Icon(Icons.info_outline), title: Text(cloudStatus))),
          // ================= WELCOME SECTION =================

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text('Welcome back,', style: textTheme.bodyMedium),

                    const SizedBox(height: 4),

                    Text(
                      userName,

                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Manage your shared expenses.',

                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              InkWell(
                borderRadius: BorderRadius.circular(50),

                onTap: () => context.go('/profile'),

                child: CircleAvatar(
                  radius: 27,

                  backgroundColor: colors.primaryContainer,

                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : '?',

                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ================= PENDING PAYMENTS =================
          if (pendingCount > 0) ...[
            pendingPaymentCard(pendingCount),

            const SizedBox(height: 16),
          ],

          // ================= BALANCE SUMMARY =================
          for (final currency in currencies)
            Builder(
              builder: (context) {
                final balance = personal[currency] ?? const PersonalBalance();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),

                  child: balanceCard(
                    currency,
                    balance.net,
                    balance.owe,
                    balance.owed,
                  ),
                );
              },
            ),

          // ================= QUICK ACTIONS =================
          const SectionTitle(title: 'Quick Actions'),

          Row(
            children: [
              Expanded(
                child: quickAction(
                  Icons.add_circle_outline,

                  'Add Expense',

                  () => context.push('/add'),
                ),
              ),

              Expanded(
                child: quickAction(
                  Icons.group_add_outlined,

                  'New Group',

                  () => context.push('/create'),
                ),
              ),

              Expanded(
                child: quickAction(
                  Icons.currency_exchange,

                  'Convert',

                  () => context.push('/currency-converter'),
                ),
              ),

              Expanded(
                child: quickAction(
                  Icons.document_scanner_outlined,

                  'Receipt',

                  () => context.push('/receipt'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ================= PAYMENT MANAGEMENT =================
          if (user != null) ...[
            const SectionTitle(title: 'Payments'),

            // Payment approval shortcut
            paymentApprovalCard(pendingCount),

            // NEW: Payment history shortcut
            paymentHistoryCard(paymentCount),

            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.location_on_outlined,
                  color: Colors.blue,
                ),
                title: const Text('GPS Location'),
                subtitle: const Text('Detect and view your current location'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/location'),
              ),
            ),

            const SizedBox(height: 16),
          ],

          // ================= GROUPS SECTION =================
          Row(
            children: [
              const Expanded(child: SectionTitle(title: 'My Groups')),

              TextButton(
                onPressed: () => context.push('/group'),

                child: const Text('View all'),
              ),
            ],
          ),

          // ================= EMPTY GROUPS =================
          if (groups.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  children: [
                    Icon(
                      Icons.groups_outlined,
                      size: 42,
                      color: colors.primary,
                    ),

                    const SizedBox(height: 12),

                    const Text('No groups yet'),

                    TextButton(
                      onPressed: () => context.push('/create'),

                      child: const Text('Create your first group'),
                    ),
                  ],
                ),
              ),
            ),

          // ================= GROUP CARDS =================
          for (final g in groups.take(3))
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),

                leading: CircleAvatar(
                  radius: 24,

                  backgroundColor: colors.primaryContainer,

                  child: Icon(
                    Icons.groups_rounded,
                    color: colors.onPrimaryContainer,
                  ),
                ),

                title: Text(
                  g.name,

                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),

                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text('${g.people.length} members'),

                    Text('Created by ${g.createdBy}'),

                    for (final currency
                        in all
                            .where((e) => e.groupId == g.id)
                            .map((e) => e.currency)
                            .toSet())
                      Text(
                        '$currency ${money(all.where((e) => e.groupId == g.id && e.currency == currency).fold<int>(0, (sum, e) => sum + e.cents))}',

                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),

                trailing: const Icon(Icons.chevron_right),

                onTap: () => context.push('/group/${g.id}'),
              ),
            ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: () => context.push('/create'),

            icon: const Icon(Icons.group_add_outlined),

            label: const Text('Create New Group'),
          ),

          const SizedBox(height: 20),

          // ================= RECENT EXPENSES =================
          const SectionTitle(title: 'Recent Expenses'),

          TextField(
            decoration: InputDecoration(
              hintText: 'Search expenses...',

              prefixIcon: const Icon(Icons.search),

              filled: true,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),

            onChanged: (value) {
              setState(() {
                query = value;
              });
            },
          ),

          const SizedBox(height: 12),

          // ================= EXPENSE FILTERS =================
          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              for (final option in ['All', 'Pending', 'Settled'])
                ChoiceChip(
                  label: Text(option),

                  selected: filter == option,

                  onSelected: (_) {
                    setState(() {
                      filter = option;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 12),

          // ================= EMPTY STATE =================
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),

              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 50,
                    color: colors.outline,
                  ),

                  const SizedBox(height: 12),

                  Text('No expenses found', style: textTheme.titleMedium),

                  const SizedBox(height: 4),

                  const Text(
                    'Add an expense or change your filters.',

                    textAlign: TextAlign.center,
                  ),

                  TextButton(
                    onPressed: () => context.push('/add'),

                    child: const Text('Add Expense'),
                  ),
                ],
              ),
            ),

          // ================= RESPONSIVE EXPENSE LIST =================
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 900
                  ? 3
                  : constraints.maxWidth > 600
                  ? 2
                  : 1;

              return GridView.builder(
                shrinkWrap: true,

                physics: const NeverScrollableScrollPhysics(),

                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,

                  mainAxisExtent: 112,

                  crossAxisSpacing: Gap.s,

                  mainAxisSpacing: Gap.s,
                ),

                itemCount: items.length,

                itemBuilder: (context, i) {
                  return ExpenseTile(
                    key: ValueKey(items[i].id),

                    expense: items[i],

                    notifier: ref.read(expensesProvider.notifier),
                  );
                },
              );
            },
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
