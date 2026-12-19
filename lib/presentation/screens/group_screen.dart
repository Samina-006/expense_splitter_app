
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/expense.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/expense_tile.dart';

class GroupScreen extends ConsumerStatefulWidget {
  final int? id;

  const GroupScreen({super.key, this.id});

  @override
  ConsumerState<GroupScreen> createState() =>
      _GroupScreenState();
}

class _GroupScreenState extends ConsumerState<GroupScreen> {
  String selectedTab = 'Expenses';
  String expenseFilter = 'All';
  String searchQuery = '';

  // ================= HELPER FUNCTIONS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  bool samePerson(String a, String b) {
    return a.trim().toLowerCase() ==
        b.trim().toLowerCase();
  }

  String formatDate(DateTime date) {
    const months = [
      'January', 'February', 'March',
      'April', 'May', 'June',
      'July', 'August', 'September',
      'October', 'November', 'December',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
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

  // ================= GROUP PERMISSIONS =================

  bool isAdmin(ExpenseGroup group) {
    final user = ref.read(appUserProvider);

    return user != null &&
        user.uid == group.adminUid;
  }

  bool isMember(ExpenseGroup group) {
    final user = ref.read(appUserProvider);

    return user != null &&
        group.memberIds.containsValue(user.uid);
  }

  ExpenseGroup? findGroup(int id) {
    return ref.read(groupsProvider)
        .where((g) => g.id == id)
        .firstOrNull;
  }

  // ================= ADD MEMBERS =================

  Future<void> addMembers(ExpenseGroup group) async {
    if (!isAdmin(group)) {
      message('Only the group admin can add members');
      return;
    }

    String input = '';

    final names = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Members'),

          content: TextFormField(
            autofocus: true,
            maxLines: 4,

            decoration: const InputDecoration(
              labelText: 'Registered Email Addresses',
              hintText: 'person@example.com',
              helperText: 'Separate registered emails with commas.',
            ),

            onChanged: (value) {
              input = value;
            },
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                final result = input
                    .split(RegExp(r'[,\n]'))
                    .map((p) => p.trim())
                    .where((p) => p.isNotEmpty)
                    .toList();

                Navigator.pop(dialogContext, result);
              },

              child: const Text('Add Members'),
            ),
          ],
        );
      },
    );

    if (!mounted || names == null) return;

    final current = findGroup(group.id);

    if (current == null || !isAdmin(current)) {
      return;
    }

    final unique = <String>[];

    for (final name in names) {
      final exists = current.people.any(
        (p) => samePerson(p, name),
      );

      final repeated = unique.any(
        (p) => samePerson(p, name),
      );

      if (!exists && !repeated) {
        unique.add(name);
      }
    }

    if (unique.isEmpty) {
      message('No new members to add');
      return;
    }

    try {
      await ref.read(groupsProvider.notifier).addMembers(
      group.id,
      unique,
    );

    if (mounted) message('${unique.length} member(s) added');
    } catch (error) {
      if (mounted) message('Could not save changes: $error');
    }
  }

  // ================= REMOVE MEMBER =================

  Future<void> removeMember(
    ExpenseGroup group,
    String person,
  ) async {
    if (!isAdmin(group)) {
      message('Only the admin can remove members');
      return;
    }

    if (samePerson(person, group.createdBy)) {
      message('The group creator cannot be removed');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Member?'),

        content: Text(
          'Remove $person from ${group.name}?\n\n'
          'Their historical expenses remain in the group, but they will lose access.',
        ),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),

            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;

    final current = findGroup(group.id);

    if (current == null || !isAdmin(current)) {
      return;
    }

    try {
      await ref.read(groupsProvider.notifier).removeMember(
      group.id,
      person,
    );

    if (mounted) message('$person removed from the group');
    } catch (error) {
      if (mounted) message('Could not save changes: $error');
    }
  }

  // ================= EDIT GROUP =================

  Future<void> editGroup(ExpenseGroup group) async {
    if (!isAdmin(group)) {
      message('Only the group admin can edit group info');
      return;
    }

    final form = GlobalKey<FormState>();

    String groupName = group.name;
    String description = group.description;

    final result = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Group Information'),

        content: Form(
          key: form,

          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [
                TextFormField(
                  initialValue: group.name,
                  maxLength: 50,

                  decoration: const InputDecoration(
                    labelText: 'Group Name',
                  ),

                  validator: (v) =>
                      (v ?? '').trim().length < 2
                          ? 'Enter a valid group name'
                          : null,

                  onChanged: (value) {
                    groupName = value;
                  },
                ),

                const SizedBox(height: 12),

                TextFormField(
                  initialValue: group.description,
                  maxLines: 3,
                  maxLength: 200,

                  decoration: const InputDecoration(
                    labelText: 'Group Description',
                  ),

                  onChanged: (value) {
                    description = value;
                  },
                ),
              ],
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },

            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    if (!mounted || result != true) return;

    final current = findGroup(group.id);

    if (current == null || !isAdmin(current)) {
      return;
    }

    try {
      await ref.read(groupsProvider.notifier).updateDetails(
      group.id,
      name: groupName.trim(),
      description: description.trim(),
    );

    if (mounted) message('Group information updated');
    } catch (error) {
      if (mounted) message('Could not save changes: $error');
    }
  }

  // ================= FINANCIAL VALUE =================

  Widget financialValue(
    String label,
    int amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          money(amount),

          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ================= PAYMENT-AWARE SUMMARY =================

  Widget summaryCard(
    String currency,
    List<Expense> expenses,
    BalanceCalculator calculator,
  ) {
    // Original total expense amount
    final total = expenses.fold<int>(
      0,
      (sum, e) => sum + e.cents,
    );

    // Original amount owed by all participants
    final originalDebt = expenses.fold<int>(
      0,
      (sum, e) => sum + calculator.originalDebt(e),
    );

    // Remaining debt after approved payments
    final outstanding = expenses.fold<int>(
      0,
      (sum, e) => sum + calculator.outstandingAmount(e),
    );

    // Total approved individual payments
    final approved = expenses.fold<int>(
      0,
      (sum, e) => sum + calculator.totalApproved(e),
    );

    // Payments waiting for recipient approval
    final pending = expenses.fold<int>(
      0,
      (sum, e) => sum + calculator.totalPending(e),
    );

    // Expenses that have been completely settled
    final settledCount = expenses.where(
      (e) => calculator.isFullySettled(e),
    ).length;

    final unsettledCount =
        expenses.length - settledCount;

    // Debt settlement progress
    final double progress = expenses.isEmpty
        ? 0.0
        : originalDebt <= 0
            ? 1.0
            : ((originalDebt - outstanding) /
                    originalDebt)
                .clamp(0.0, 1.0)
                .toDouble();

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
          const Text(
            'Total Group Expenses',

            style: TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '$currency ${money(total)}',

            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '${expenses.length} recorded expenses',

            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 16),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          // Outstanding and approved amounts

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: financialValue(
                  'Outstanding debt',
                  outstanding,
                  const Color(0xFFFFB4AB),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: financialValue(
                  'Approved payments',
                  approved,
                  const Color(0xFF86EFAC),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Pending approval and original debt

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: financialValue(
                  'Awaiting approval',
                  pending,
                  const Color(0xFFFFD580),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: financialValue(
                  'Original shared debt',
                  originalDebt,
                  Colors.white,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          // Expense status counts

          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      color: Color(0xFFFFD580),
                      size: 18,
                    ),

                    const SizedBox(width: 6),

                    Flexible(
                      child: Text(
                        '$unsettledCount pending',

                        style: const TextStyle(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF86EFAC),
                      size: 18,
                    ),

                    const SizedBox(width: 6),

                    Flexible(
                      child: Text(
                        '$settledCount settled',

                        style: const TextStyle(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Settlement progress

          LinearProgressIndicator(
            value: progress,

            color: const Color(0xFF86EFAC),
            backgroundColor: Colors.white24,

            minHeight: 7,

            borderRadius: BorderRadius.circular(8),
          ),

          const SizedBox(height: 8),

          Text(
            expenses.isEmpty
                ? 'No expenses yet'
                : '${(progress * 100).toStringAsFixed(0)}% of debt cleared',

            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Pending payments do not reduce debt '
            'until the recipient approves them.',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ================= EXPENSES TAB =================

  List<Widget> expensesTab(
    ExpenseGroup group,
    List<Expense> expenses,
    BalanceCalculator calculator,
  ) {
    final items = expenses.where((e) {
      final query = searchQuery.trim().toLowerCase();

      final matchesSearch =
          e.title.toLowerCase().contains(query) ||
          e.payer.toLowerCase().contains(query);

      // Automatic settlement detection
      final isSettled = calculator.isFullySettled(e);

      final matchesFilter =
          expenseFilter == 'All' ||
          (expenseFilter == 'Pending' && !isSettled) ||
          (expenseFilter == 'Settled' && isSettled);

      return matchesSearch && matchesFilter;
    }).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));

    return [
      const SectionTitle(title: 'Group Expenses'),

      TextFormField(
        initialValue: searchQuery,

        decoration: const InputDecoration(
          hintText: 'Search group expenses...',
          prefixIcon: Icon(Icons.search),
        ),

        onChanged: (value) {
          setState(() {
            searchQuery = value;
          });
        },
      ),

      Wrap(
        spacing: 8,
        runSpacing: 8,

        children: [
          for (final option in [
            'All',
            'Pending',
            'Settled',
          ])
            ChoiceChip(
              label: Text(option),
              selected: expenseFilter == option,

              onSelected: (_) {
                setState(() {
                  expenseFilter = option;
                });
              },
            ),
        ],
      ),

      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),

          child: Column(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 48,
              ),

              SizedBox(height: 12),

              Text('No expenses found'),

              Text(
                'Add an expense or change your filters.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

      for (final e in items)
        ExpenseTile(
          key: ValueKey(e.id),
          expense: e,

          notifier: ref.read(
            expensesProvider.notifier,
          ),
        ),

      if (isAdmin(group))
        PrimaryButton(
          label: '+ Add Expense',

          onPressed: () =>
              context.push('/add?group=${group.id}'),
        )
      else
        const Text(
          'Only the group admin can add expenses.',
          textAlign: TextAlign.center,
        ),
    ];
  }

  // ================= MEMBERS TAB =================

  List<Widget> membersTab(
    ExpenseGroup group,
    bool admin,
    String userName,
  ) {
    final colors = Theme.of(context).colorScheme;

    return [
      Row(
        children: [
          Expanded(
            child: SectionTitle(
              title: 'Members (${group.people.length})',
            ),
          ),

          if (admin)
            TextButton.icon(
              onPressed: () => addMembers(group),

              icon: const Icon(Icons.person_add),
              label: const Text('Add'),
            ),
        ],
      ),

      for (final person in group.people)
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: colors.primaryContainer,

              child: Text(
                initials(person),

                style: TextStyle(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),

            title: Text(
              samePerson(person, userName)
                  ? '$person (You)'
                  : person,
            ),

            subtitle: Text(
              samePerson(person, group.createdBy)
                  ? 'Group Creator'
                  : 'Group Member',
            ),

            trailing: samePerson(
              person,
              group.createdBy,
            )
                ? Chip(
                    label: const Text('Admin'),

                    backgroundColor:
                        colors.secondaryContainer,
                  )
                : admin
                    ? IconButton(
                        tooltip: 'Remove member',

                        icon: const Icon(
                          Icons.person_remove_outlined,
                        ),

                        onPressed: () =>
                            removeMember(group, person),
                      )
                    : null,
          ),
        ),

      if (admin)
        OutlinedButton.icon(
          onPressed: () => addMembers(group),

          icon: const Icon(
            Icons.person_add_alt_1,
          ),

          label: const Text('Add More Members'),
        ),

      const SizedBox(height: 8),

      AppCard(
        title: 'Member Information',

        subtitle: admin
            ? 'You are the group admin. You can '
                'manage members and group information.'
            : 'Only the group creator can manage '
                'members and group information.',

        icon: Icons.info_outline,
      ),
    ];
  }

  // ================= PAYMENT-AWARE BALANCES =================

  List<Widget> balancesTab(
    ExpenseGroup group,
    List<Expense> expenses,
    BalanceCalculator calculator,
  ) {
    // NEW: Calculate balances after approved payments
    final balances = calculator.netBalances(
      groupId: group.id,
    );

    final colors = Theme.of(context).colorScheme;

    final userName =
        ref.watch(appUserProvider)?.memberKey ?? '';

    final currencies = <String>{
      ...expenses.map((e) => e.currency),
    };

    return [
      const SectionTitle(title: 'Group Balances'),

      const Text(
        'Positive balances receive money. '
        'Negative balances owe money.',
      ),

      if (currencies.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),

          child: Center(
            child: Text('No balances yet'),
          ),
        ),

      for (final currency in currencies) ...[
        SectionTitle(title: '$currency Balances'),

        // Include former members with historical expenses

        for (final person in <String>{
          ...group.people,
          ...(balances[currency]?.keys ??
              const <String>[]),
        })
          Builder(
            builder: (context) {
              final value =
                  balances[currency]?[person] ?? 0;

              final currentMember = group.people.any(
                (p) => samePerson(p, person),
              );

              final status = value > 0
                  ? 'Receives money'
                  : value < 0
                      ? 'Owes money'
                      : 'Net balance clear';

              final personal = calculator.personalBalances(
                person,
                groupId: group.id,
              )[currency] ?? const PersonalBalance();

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        colors.primaryContainer,

                    child: Text(
                      initials(person),

                      style: TextStyle(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),

                  title: Text(
                    samePerson(person, userName)
                        ? '$person (You)'
                        : person,
                  ),

                  subtitle: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        currentMember
                            ? status
                            : '$status • Former member',
                      ),

                      if (personal.owe > 0)
                        Text(
                          'Owes: ${money(personal.owe)}',

                          style: TextStyle(
                            color: colors.error,
                            fontSize: 12,
                          ),
                        ),

                      if (personal.owed > 0)
                        Text(
                          'Receives: ${money(personal.owed)}',

                          style: const TextStyle(
                            color: Color(0xFF16A34A),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),

                  trailing: Text(
                    '$currency '
                    '${value > 0 ? '+' : ''}'
                    '${money(value)}',

                    style: TextStyle(
                      fontWeight: FontWeight.bold,

                      color: value > 0
                          ? const Color(0xFF16A34A)
                          : value < 0
                              ? colors.error
                              : colors.onSurface,
                    ),
                  ),
                ),
              );
            },
          ),
      ],

      const SizedBox(height: 16),

      const AppCard(
        title: 'About Settlements',

        subtitle: 'Approved individual payments reduce '
            'outstanding balances automatically. Pending '
            'or rejected payments do not reduce debt. '
            'A zero net balance does not necessarily mean '
            'that all individual debts are paid.',

        icon: Icons.account_balance_wallet_outlined,
      ),
    ];
  }

  // ================= GROUP LIST =================

  List<Widget> groupList(
    List<ExpenseGroup> groups,
    List<Expense> expenses,
  ) {
    final colors = Theme.of(context).colorScheme;

    return [
      const SectionTitle(title: 'My Groups'),

      const Text(
        'Manage your groups and shared expenses.',
      ),

      const SizedBox(height: 12),

      if (groups.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),

          child: Center(
            child: Text('No groups created yet'),
          ),
        ),

      for (final group in groups)
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),

            leading: CircleAvatar(
              radius: 26,

              backgroundColor: colors.primaryContainer,

              child: Icon(
                Icons.groups_rounded,
                color: colors.onPrimaryContainer,
              ),
            ),

            title: Text(
              group.name,

              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            subtitle: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text('${group.people.length} members'),

                Text('Created by ${group.createdBy}'),

                Text(
                  '${expenses.where(
                    (e) => e.groupId == group.id,
                  ).length} expenses',
                ),

                if (isAdmin(group))
                  Text(
                    'You are the admin',

                    style: TextStyle(
                      color: colors.primary,
                    ),
                  ),
              ],
            ),

            trailing: const Icon(Icons.chevron_right),

            onTap: () =>
                context.push('/group/${group.id}'),
          ),
        ),

      const SizedBox(height: 12),

      PrimaryButton(
        label: '+ Create Group',

        onPressed: () => context.push('/create'),
      ),
    ];
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(groupsProvider);

    final allExpenses = ref.watch(expensesProvider);

    // NEW: Watch payment-aware balance calculator
    final calculator = ref.watch(
      balanceCalculatorProvider,
    );

    final user = ref.watch(appUserProvider);

    final userName = user?.memberKey ?? 'Guest';

    final colors = Theme.of(context).colorScheme;

    final textTheme = Theme.of(context).textTheme;

    final group = groups
        .where((g) => g.id == widget.id)
        .firstOrNull;

    final expenses = allExpenses
        .where((e) => e.groupId == widget.id)
        .toList();

    final admin = group != null && isAdmin(group);

    final currencies = <String>{
      ...expenses.map((e) => e.currency),
    };

    if (currencies.isEmpty) {
      currencies.add('PKR');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.id == null
              ? 'Groups'
              : 'Group Details',
        ),

        actions: [
          if (group != null && admin)
            IconButton(
              tooltip: 'Edit Group Information',

              icon: const Icon(
                Icons.edit_outlined,
              ),

              onPressed: () => editGroup(group),
            ),
        ],
      ),

      bottomNavigationBar: const BottomNav(index: 1),

      floatingActionButton:
          group != null && isAdmin(group)
              ? FloatingActionButton(
                  tooltip: 'Add Expense',

                  onPressed: () => context.push(
                    '/add?group=${group.id}',
                  ),

                  child: const Icon(Icons.add),
                )
              : null,

      body: ScreenBody(
        children: [
          // ================= ALL GROUPS =================

          if (widget.id == null)
            ...groupList(groups, allExpenses)

          // ================= GROUP NOT FOUND =================

          else if (group == null) ...[
            const Center(
              child: Text('Group not found'),
            ),

            PrimaryButton(
              label: 'Back to Groups',

              onPressed: () => context.go('/group'),
            ),
          ]

          // ================= GROUP DETAILS =================

          else ...[
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 52,

                    backgroundColor:
                        colors.primaryContainer,

                    child: Icon(
                      Icons.groups_rounded,
                      size: 52,
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    group.name,

                    textAlign: TextAlign.center,

                    style: textTheme.headlineSmall
                        ?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'Group • ${group.people.length} members',

                    style: textTheme.bodyMedium,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    group.description.isEmpty
                        ? 'No group description'
                        : group.description,

                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Created by ${group.createdBy}',

                    style: textTheme.bodyMedium,
                  ),

                  Text(
                    'Created on ${formatDate(group.createdAt)}',

                    style: textTheme.bodySmall,
                  ),

                  const SizedBox(height: 12),

                  if (admin)
                    Chip(
                      avatar: const Icon(
                        Icons.verified_user_outlined,
                      ),

                      label: const Text(
                        'You are the Admin',
                      ),

                      backgroundColor:
                          colors.primaryContainer,
                    )
                  else
                    Chip(
                      label: Text(
                        isMember(group)
                            ? 'Group Member'
                            : 'Not a Member',
                      ),
                    ),
                ],
              ),
            ),

            if (admin)
              OutlinedButton.icon(
                onPressed: () => editGroup(group),

                icon: const Icon(Icons.edit),

                label: const Text('Edit Group Info'),
              ),

            const SizedBox(height: 16),

            // ================= FINANCIAL SUMMARY =================

            for (final currency in currencies)
              summaryCard(
                currency,

                expenses.where(
                  (e) => e.currency == currency,
                ).toList(),

                calculator,
              ),

            const SizedBox(height: 16),

            // ================= GROUP TABS =================

            Center(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,

                children: [
                  for (final tab in [
                    'Expenses',
                    'Members',
                    'Balances',
                  ])
                    ChoiceChip(
                      avatar: Icon(
                        tab == 'Expenses'
                            ? Icons.receipt_long
                            : tab == 'Members'
                                ? Icons.people_outline
                                : Icons.account_balance_wallet,

                        size: 18,
                      ),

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
            ),

            const SizedBox(height: 16),

            // ================= SELECTED TAB =================

            if (selectedTab == 'Expenses')
              ...expensesTab(
                group,
                expenses,
                calculator,
              ),

            if (selectedTab == 'Members')
              ...membersTab(
                group,
                admin,
                userName,
              ),

            if (selectedTab == 'Balances')
              ...balancesTab(
                group,
                expenses,
                calculator,
              ),
          ],

          const SizedBox(height: 80),
        ],
      ),
    );
  }
}
