import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/biometric_service.dart';
import '../../data/expense.dart';
import '../../data/receipt_provider.dart';
import '../../data/payment_provider.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';
import '../widgets/expense_tile.dart';

class DetailScreen extends ConsumerWidget {
  final int id;

  const DetailScreen({super.key, required this.id});

  // ================= HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  String initials(String name) {
    if (name.trim().isEmpty) return '?';

    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }

    return parts.first[0].toUpperCase();
  }

  void message(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ================= EDIT EXPENSE =================

  void editExpense(BuildContext context, WidgetRef ref, Expense expense) {
    final notifier = ref.read(expensesProvider.notifier);

    if (!notifier.canModifyExpense(expense.id)) {
      showExpenseProtected(ScaffoldMessenger.of(context));
      return;
    }

    context.push('/edit/${expense.id}');
  }

  // ================= DELETE EXPENSE =================

  Future<void> removeExpense(
    BuildContext context,
    WidgetRef ref,
    Expense expense,
  ) async {
    final notifier = ref.read(expensesProvider.notifier);

    if (!notifier.canModifyExpense(expense.id)) {
      showExpenseProtected(ScaffoldMessenger.of(context));
      return;
    }

    final confirm = await confirmDelete(context);

    if (!confirm || !context.mounted) return;

    final current = ref
        .read(expensesProvider)
        .where((e) => e.id == expense.id)
        .firstOrNull;

    if (current == null) return;

    final messenger = ScaffoldMessenger.of(context);

    if (!notifier.canModifyExpense(expense.id)) {
      showExpenseProtected(messenger);
      return;
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }

    await deleteExpense(messenger, notifier, current);
  }

  // ================= MANUAL SETTLEMENT =================

  Future<void> changeSettlement(
    BuildContext context,
    WidgetRef ref,
    Expense expense,
  ) async {
    final notifier = ref.read(expensesProvider.notifier);

    if (!notifier.canModifyExpense(expense.id)) {
      showExpenseProtected(ScaffoldMessenger.of(context));
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: Text(expense.settled ? 'Mark as Pending?' : 'Mark as Settled?'),

        content: Text(
          expense.settled
              ? 'This expense will become outstanding again '
                    'and balances will be recalculated.'
              : 'This will mark the entire expense as '
                    'manually settled.\n\n'
                    'Only continue if all related debts '
                    'have been cleared.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),

            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    final current = ref
        .read(expensesProvider)
        .where((e) => e.id == expense.id)
        .firstOrNull;

    if (current == null) return;

    if (current.settled != expense.settled) return;

    if (!notifier.canModifyExpense(expense.id)) {
      showExpenseProtected(ScaffoldMessenger.of(context));
      return;
    }

    try {
      await notifier.toggle(expense.id);
      if (!context.mounted) return;

      message(
        context,
        expense.settled
            ? 'Expense marked as pending'
            : 'Expense marked as settled',
      );
    } catch (error) {
      if (context.mounted) message(context, 'Could not change settlement: $error');
    }
  }

  Future<void> manageReceivingDetails(BuildContext context, WidgetRef ref, Expense expense,
      {bool revoke = false}) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(revoke ? 'Stop sharing receiving details?' : 'Share receiving details?'),
        content: Text(revoke
          ? 'The receiving details will no longer be available from this expense.'
          : 'Share a copy of your configured receiving accounts with current participants '
            'of this expense. Share again if you change your account details. '
            'Use fictional details for testing.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(revoke ? 'Stop sharing' : 'Share')),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    final user = ref.read(appUserProvider);
    if (user == null) return;
    final biometricAllowed = await BiometricService().authenticateIfEnabled(
      user.email,
      reason: revoke
          ? 'Verify your identity before revoking shared receiving details'
          : 'Verify your identity before sharing receiving details',
    );
    if (!context.mounted) return;
    if (!biometricAllowed) {
      message(context, 'Biometric verification is required for this action.');
      return;
    }
    final error = await ref.read(appUserProvider.notifier).shareReceivingDetails(expense.id, revoke: revoke);
    if (!context.mounted) return;
    message(context, error ?? (revoke ? 'Receiving details no longer shared.' : 'Receiving details shared with expense participants.'));
  }

  // ================= PAYER CARD =================

  Widget payerCard(
    Expense expense,
    String userName,
    BalanceCalculator calculator,
  ) {
    final isPayer = expense.payer == userName;

    final myShare = expense.shareFor(userName);

    final othersOwe = calculator.outstandingAmount(expense);

    final myDebt = calculator.remainingShare(expense, userName);

    return Container(
      padding: const EdgeInsets.all(20),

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
          const Text(
            'Paid By',

            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              CircleAvatar(
                radius: 25,

                backgroundColor: Colors.white24,

                child: Text(
                  initials(expense.payer),

                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      isPayer ? '${expense.payer} (You)' : expense.payer,

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Text(
                      'Expense payer',

                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Divider(color: Colors.white30),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Your original share',

                      style: TextStyle(color: Colors.white70),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      '${expense.currency} '
                      '${money(myShare)}',

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      isPayer ? 'Still owed to you' : 'You still owe',

                      style: const TextStyle(color: Colors.white70),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      '${expense.currency} '
                      '${money(isPayer ? othersOwe : myDebt)}',

                      style: TextStyle(
                        color: isPayer
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFFFFB4AB),

                        fontSize: 18,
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

  // ================= SUMMARY ROW =================

  Widget summaryRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),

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

  // ================= INDIVIDUAL SHARE =================

  Widget shareCard(
    BuildContext context,
    Expense expense,
    String person,
    String userName,
    BalanceCalculator calculator,
  ) {
    final colors = Theme.of(context).colorScheme;

    final share = expense.shareFor(person);

    final percentage = expense.cents == 0 ? 0.0 : share * 100 / expense.cents;

    final isPayer = person == expense.payer;

    final isCurrentUser = person == userName;

    final approved = calculator.approvedAmount(expense, person);

    final pending = calculator.pendingAmount(expense, person);

    final remaining = calculator.remainingShare(expense, person);

    final available = calculator.availableToPay(expense, person);

    String status;

    Color statusColor = colors.primary;

    if (isPayer) {
      status = 'Payer • Own share';
    } else if (share == 0) {
      status = 'No amount owed';
      statusColor = const Color(0xFF16A34A);
    } else if (expense.settled) {
      status = 'Manually settled';
      statusColor = const Color(0xFF16A34A);
    } else if (remaining == 0) {
      status = 'Fully paid';
      statusColor = const Color(0xFF16A34A);
    } else if (pending > 0) {
      status = 'Awaiting approval';
      statusColor = const Color(0xFFD97706);
    } else if (approved > 0) {
      status = 'Partially paid';
      statusColor = const Color(0xFFD97706);
    } else {
      status = 'Unpaid';
      statusColor = colors.error;
    }

    final paymentProgress = isPayer || share == 0
        ? 1.0
        : ((share - remaining) / share).clamp(0.0, 1.0).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,

                  backgroundColor: colors.primaryContainer,

                  child: Text(
                    initials(person),

                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        isCurrentUser ? '$person (You)' : person,

                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        status,

                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,

                    children: [
                      Text(
                        '${expense.currency} ${money(share)}',

                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),

                      Text(
                        '${percentage.toStringAsFixed(2)}%',

                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Original split percentage
            LinearProgressIndicator(
              value: (percentage / 100).clamp(0.0, 1.0).toDouble(),

              minHeight: 5,

              borderRadius: BorderRadius.circular(8),

              backgroundColor: colors.surfaceContainerHighest,

              color: colors.primary,
            ),

            // Individual payment information
            if (!isPayer) ...[
              const SizedBox(height: 10),

              const Divider(),

              summaryRow(
                'Approved payments',

                '${expense.currency} ${money(approved)}',

                color: const Color(0xFF16A34A),
              ),

              summaryRow(
                'Awaiting approval',

                '${expense.currency} ${money(pending)}',

                color: const Color(0xFFD97706),
              ),

              summaryRow(
                'Remaining debt',

                '${expense.currency} ${money(remaining)}',

                color: remaining == 0 ? const Color(0xFF16A34A) : colors.error,
              ),

              if (isCurrentUser && remaining > 0)
                summaryRow(
                  'Available to pay',

                  '${expense.currency} ${money(available)}',
                ),

              const SizedBox(height: 8),

              Text(
                '${(paymentProgress * 100).toStringAsFixed(0)}% cleared',

                style: Theme.of(context).textTheme.bodySmall,
              ),

              const SizedBox(height: 6),

              LinearProgressIndicator(
                value: paymentProgress,

                minHeight: 7,

                borderRadius: BorderRadius.circular(8),

                backgroundColor: colors.surfaceContainerHighest,

                color: const Color(0xFF16A34A),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= PAYMENT HISTORY =================

  List<Widget> paymentHistory(
    BuildContext context,
    WidgetRef ref,
    Expense expense,
    String userName,
  ) {
    final payments =
        ref
            .watch(paymentsProvider)
            .where(
              (p) =>
                  p.expenseId == expense.id &&
                  (p.sender == userName || p.receiver == userName),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final colors = Theme.of(context).colorScheme;

    return [
      const SectionTitle(title: 'Payment History'),

      if (payments.isEmpty)
        const AppCard(
          title: 'No payment records',

          subtitle:
              'Your payments for this expense '
              'will appear here.',

          icon: Icons.history,
        ),

      for (final payment in payments)
        Card(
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
                        payment.isApproved
                            ? Icons.check_circle_outline
                            : payment.isRejected
                            ? Icons.cancel_outlined
                            : Icons.schedule,

                        color: colors.onPrimaryContainer,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Text(
                            '${payment.sender} → '
                            '${payment.receiver}',

                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),

                          Text(payment.methodName),
                        ],
                      ),
                    ),

                    Text(
                      payment.amount,

                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Text(
                  payment.statusName,

                  style: TextStyle(
                    color: payment.isApproved
                        ? const Color(0xFF16A34A)
                        : payment.isRejected
                        ? colors.error
                        : const Color(0xFFD97706),

                    fontWeight: FontWeight.w600,
                  ),
                ),

                if (payment.transactionReference.isNotEmpty)
                  Text(
                    'Reference: '
                    '${payment.transactionReference}',
                  ),

                if (payment.note.isNotEmpty) Text('Note: ${payment.note}'),

                if (payment.rejectionReason.isNotEmpty)
                  Text(
                    'Reason: ${payment.rejectionReason}',

                    style: TextStyle(color: colors.error),
                  ),
              ],
            ),
          ),
        ),
    ];
  }

  // ================= FINANCIAL SUMMARY =================

  Widget expenseSummary(
    BuildContext context,
    Expense expense,
    BalanceCalculator calculator,
  ) {
    final colors = Theme.of(context).colorScheme;

    final textTheme = Theme.of(context).textTheme;

    final totalAllocated = expense.shares.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );

    final originalDebt = calculator.originalDebt(expense);

    final outstanding = calculator.outstandingAmount(expense);

    final approved = calculator.totalApproved(expense);

    final pending = calculator.totalPending(expense);

    final progress = calculator.paymentProgress(expense);

    final validSplit = expense.isValidSplit;

    return Card(
      color: colors.surfaceContainerHighest,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text('Expense Summary', style: textTheme.titleLarge),

            const SizedBox(height: 12),

            summaryRow('Total expense', expense.amount),

            summaryRow(
              'Total allocated',

              '${expense.currency} '
                  '${money(totalAllocated)}',

              color: validSplit ? const Color(0xFF16A34A) : colors.error,
            ),

            summaryRow(
              'Payer own share',

              expense.formattedShare(expense.payer),
            ),

            summaryRow(
              'Original shared debt',

              '${expense.currency} '
                  '${money(originalDebt)}',
            ),

            const Divider(),

            summaryRow(
              'Approved payments',

              '${expense.currency} '
                  '${money(approved)}',

              color: const Color(0xFF16A34A),
            ),

            summaryRow(
              'Awaiting approval',

              '${expense.currency} '
                  '${money(pending)}',

              color: const Color(0xFFD97706),
            ),

            summaryRow(
              'Outstanding amount',

              '${expense.currency} '
                  '${money(outstanding)}',

              color: outstanding == 0 ? const Color(0xFF16A34A) : colors.error,
            ),

            const SizedBox(height: 16),

            summaryRow(
              'Settlement progress',

              '${(progress * 100).toStringAsFixed(2)}%',
            ),

            LinearProgressIndicator(
              value: progress,

              minHeight: 9,

              borderRadius: BorderRadius.circular(8),

              backgroundColor: colors.surface,

              color: const Color(0xFF16A34A),
            ),

            const SizedBox(height: 12),

            if (expense.settled)
              const Text('This expense was manually marked as settled.')
            else
              const Text(
                'Pending payments do not reduce outstanding '
                'debt until approved.',
              ),

            const Divider(),

            Row(
              children: [
                Icon(
                  validSplit ? Icons.check_circle_outline : Icons.warning_amber,

                  color: validSplit ? const Color(0xFF16A34A) : colors.error,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    validSplit
                        ? 'All shares are correctly allocated'
                        : 'Expense allocation is invalid',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expensesProvider);

    final groups = ref.watch(groupsProvider);

    final user = ref.watch(appUserProvider);

    final payments = ref.watch(paymentsProvider);

    final receipt = ref.watch(expenseReceiptProvider(id));

    final calculator = ref.watch(balanceCalculatorProvider);

    final userName = user?.memberKey ?? '';

    final expense = expenses.where((e) => e.id == id).firstOrNull;

    final colors = Theme.of(context).colorScheme;

    final textTheme = Theme.of(context).textTheme;

    // ================= EXPENSE NOT FOUND =================

    if (expense == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Expense Details')),

        body: ScreenBody(
          children: [
            const SizedBox(height: 32),

            const Icon(Icons.receipt_long_outlined, size: 60),

            const Center(child: Text('Expense not found')),

            PrimaryButton(
              label: 'Back to Home',

              onPressed: () => context.go('/home'),
            ),
          ],
        ),
      );
    }

    final group = groups.where((g) => g.id == expense.groupId).firstOrNull;

    // ================= EXPENSE PROTECTION =================

    final isProtected = payments.any(
      (p) => p.expenseId == expense.id,
    );

    final isSettled = calculator.isFullySettled(expense);

    final approved = calculator.totalApproved(expense);

    final pending = calculator.totalPending(expense);

    final involved =
        user != null &&
        (expense.payer == userName || expense.people.contains(userName));

    final isPayer = user != null && expense.payer == userName;

    final myDebt = calculator.remainingShare(expense, userName);

    final available = calculator.availableToPay(expense, userName);

    final canPay = involved && !isPayer && !isSettled && available > 0;

    String expenseStatus;

    if (expense.settled) {
      expenseStatus = 'Manually Settled';
    } else if (isSettled) {
      expenseStatus = 'Settled';
    } else if (approved > 0) {
      expenseStatus = 'Partially Settled';
    } else if (pending > 0) {
      expenseStatus = 'Awaiting Approval';
    } else {
      expenseStatus = 'Pending Settlement';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Details'),

        actions: [
          if (isProtected)
            IconButton(
              tooltip: 'Expense Protected',

              icon: const Icon(Icons.lock_outline),

              onPressed: () {
                showExpenseProtected(ScaffoldMessenger.of(context));
              },
            ),

          IconButton(
            tooltip: 'Edit Expense',

            icon: const Icon(Icons.edit_outlined),

            onPressed: (isProtected || !ref.read(expensesProvider.notifier).isAdmin(expense.groupId))
                ? null
                : () => editExpense(context, ref, expense),
          ),

          IconButton(
            tooltip: 'Delete Expense',

            icon: const Icon(Icons.delete_outline),

            onPressed: (isProtected || !ref.read(expensesProvider.notifier).isAdmin(expense.groupId))
                ? null
                : () => removeExpense(context, ref, expense),
          ),
        ],
      ),

      body: ScreenBody(
        children: [
          // ================= EXPENSE HEADER =================

          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 45,

                  backgroundColor: colors.primaryContainer,

                  child: Icon(
                    isProtected
                        ? Icons.lock_outline
                        : Icons.receipt_long_rounded,

                    size: 45,

                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  expense.title,

                  textAlign: TextAlign.center,

                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  group?.name ?? 'Unknown Group',

                  style: textTheme.bodyMedium,
                ),

                const SizedBox(height: 12),

                Text(
                  expense.amount,

                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Chip(
                  avatar: Icon(
                    isSettled ? Icons.check_circle_outline : Icons.schedule,

                    size: 18,
                  ),

                  label: Text(expenseStatus),

                  backgroundColor: isSettled
                      ? colors.secondaryContainer
                      : colors.tertiaryContainer,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ================= PAYER INFORMATION =================
          payerCard(expense, userName, calculator),

          if (!involved)
            const Center(
              child: Text(
                'You are not a participant in this expense.',

                textAlign: TextAlign.center,
              ),
            ),

          const SizedBox(height: 16),

          // ================= SETTLE UP =================
          if (canPay) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 36),

                    const SizedBox(height: 8),

                    Text('Pay ${expense.payer}', style: textTheme.titleLarge),

                    const SizedBox(height: 8),

                    Text(
                      'Remaining debt: '
                      '${expense.currency} ${money(myDebt)}',
                    ),

                    Text(
                      'Available to pay: '
                      '${expense.currency} ${money(available)}',
                    ),

                    const SizedBox(height: 12),

                    PrimaryButton(
                      label: 'Settle Up',

                      onPressed: () {
                        context.push('/payment/${expense.id}');
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (involved && !isPayer && myDebt > 0 && available == 0)
            const AppCard(
              title: 'Payment Awaiting Approval',

              subtitle:
                  'Your submitted payments cover the '
                  'remaining debt. Wait for the recipient '
                  'to review them.',

              icon: Icons.schedule,
            ),

          const SizedBox(height: 20),

          // ================= SPLITTING INFORMATION =================
          const SectionTitle(title: 'Splitting Information'),

          AppCard(
            title: '${expense.splitType} Split',

            subtitle: expense.splitType == 'Equal'
                ? 'Amount divided equally'
                : expense.splitType == 'Custom'
                ? 'Individual amounts assigned manually'
                : 'Amount divided using percentages',

            icon: Icons.pie_chart_outline,
          ),

          AppCard(
            title: '${expense.people.length} Participants',

            subtitle: expense.people.join(', '),

            icon: Icons.people_outline,
          ),

          const SizedBox(height: 16),

          // ================= INDIVIDUAL PAYMENTS =================
          const SectionTitle(title: 'Individual Payment Details'),

          for (final person in expense.people)
            shareCard(context, expense, person, userName, calculator),

          const SizedBox(height: 16),

          // ================= EXPENSE SUMMARY =================
          expenseSummary(context, expense, calculator),

          const SizedBox(height: 20),

          // ================= PAYMENT HISTORY =================
          if (involved) ...paymentHistory(context, ref, expense, userName),

          const SizedBox(height: 20),

          // ================= GROUP INFORMATION =================
          const SectionTitle(title: 'Group Information'),

          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,

                child: Icon(
                  Icons.groups_outlined,

                  color: colors.onPrimaryContainer,
                ),
              ),

              title: Text(group?.name ?? 'Unknown Group'),

              subtitle: Text(
                group == null
                    ? 'Group unavailable'
                    : '${group.people.length} members',
              ),

              trailing: const Icon(Icons.chevron_right),

              onTap: group == null
                  ? null
                  : () => context.push('/group/${group.id}'),
            ),
          ),

          const SizedBox(height: 16),

          // ================= RECEIPT =================
          const SectionTitle(title: 'Receipt'),

          if (!involved)
            const AppCard(
              title: 'Receipt Unavailable',
              subtitle: 'Only expense participants can view receipts.',
              icon: Icons.lock_outline,
            )
          else if (receipt == null)
            const AppCard(
              title: 'No Receipt Attached',
              subtitle: 'The expense payer can attach a receipt.',
              icon: Icons.receipt_long_outlined,
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => Dialog(
                          child: SizedBox(
                            height:
                                MediaQuery.sizeOf(dialogContext).height * 0.75,
                            child: Column(
                              children: [
                                ListTile(
                                  title: const Text('Receipt Preview'),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                  ),
                                ),
                                Expanded(
                                  child: InteractiveViewer(
                                    minScale: 0.5,
                                    maxScale: 5,
                                    child: Image.memory(
                                      receipt.bytes,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: double.infinity,
                      height: 240,
                      child: Image.memory(
                        receipt.bytes,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Text('Unable to display receipt'),
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF16A34A),
                    ),
                    title: const Text('Receipt Attached'),
                    subtitle: Text(
                      '${receipt.fileName}\n'
                      '${receipt.sizeInKB.toStringAsFixed(2)} KB',
                    ),
                    trailing: const Icon(Icons.zoom_in),
                  ),
                ],
              ),
            ),

          if (isPayer && (receipt == null || receipt.uploadedBy == user?.email))
            OutlinedButton.icon(
              onPressed: () {
                context.push('/receipt/${expense.id}');
              },
              icon: const Icon(Icons.attach_file),
              label: Text(
                receipt == null ? 'Attach Receipt' : 'Manage Receipt',
              ),
            ),

          const SizedBox(height: 20),

          if (isPayer && !expense.settled) ...[
            const SectionTitle(title: 'Receiving Account Details'),
            OutlinedButton.icon(
              onPressed: () => manageReceivingDetails(context, ref, expense),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share / Update Receiving Details'),
            ),
            TextButton(
              onPressed: () => manageReceivingDetails(context, ref, expense, revoke: true),
              child: const Text('Stop Sharing Receiving Details'),
            ),
          ],

          // ================= EXPENSE ACTIONS =================
          const SectionTitle(title: 'Expense Actions'),

          if (isProtected)
            const AppCard(
              title: 'Expense Protected',

              subtitle:
                  'This expense contains payment history. '
                  'Editing, deletion and manual '
                  'settlement are disabled to protect '
                  'financial records.',

              icon: Icons.lock_outline,
            ),

          if (!isProtected && ref.read(expensesProvider.notifier).isAdmin(expense.groupId))
            PrimaryButton(
              label: expense.settled ? 'Mark as Pending' : 'Mark as Settled',

              onPressed: () => changeSettlement(context, ref, expense),
            ),

          OutlinedButton.icon(
            onPressed: (isProtected || !ref.read(expensesProvider.notifier).isAdmin(expense.groupId))
                ? null
                : () => editExpense(context, ref, expense),

            icon: const Icon(Icons.edit_outlined),

            label: const Text('Edit Expense'),
          ),

          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: colors.error),

            onPressed: (isProtected || !ref.read(expensesProvider.notifier).isAdmin(expense.groupId))
                ? null
                : () => removeExpense(context, ref, expense),

            icon: const Icon(Icons.delete_outline),

            label: const Text('Delete Expense'),
          ),

          const SizedBox(height: 12),

          const Center(
            child: Text(
              'Payment approval is a bookkeeping '
              'acknowledgment, not independent verification '
              'of a real money transfer.',

              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
