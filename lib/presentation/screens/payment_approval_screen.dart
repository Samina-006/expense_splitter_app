
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/biometric_service.dart';
import '../../data/payment.dart';
import '../../data/payment_provider.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class PaymentApprovalScreen extends ConsumerStatefulWidget {
  const PaymentApprovalScreen({super.key});

  @override
  ConsumerState<PaymentApprovalScreen> createState() =>
      _PaymentApprovalScreenState();
}

class _PaymentApprovalScreenState
    extends ConsumerState<PaymentApprovalScreen> {

  String selectedFilter = 'Pending';

  String search = '';

  final Set<int> processing = {};

  // ================= HELPER FUNCTIONS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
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

  String formatDate(DateTime date) {
    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');

    final month = local.month.toString().padLeft(2, '0');

    final hour = local.hour.toString().padLeft(2, '0');

    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/${local.year} • $hour:$minute';
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Color statusColor(Payment payment) {
    if (payment.isApproved) {
      return const Color(0xFF16A34A);
    }

    if (payment.isRejected) {
      return Theme.of(context).colorScheme.error;
    }

    return const Color(0xFFD97706);
  }

  IconData statusIcon(Payment payment) {
    if (payment.isApproved) {
      return Icons.check_circle_outline;
    }

    if (payment.isRejected) {
      return Icons.cancel_outlined;
    }

    return Icons.schedule;
  }

  // ================= APPROVE PAYMENT =================

  Future<void> approvePayment(Payment payment) async {
    if (processing.contains(payment.id)) return;

    final user = ref.read(appUserProvider);

    if (user == null || user.memberKey != payment.receiver) {
      message('Only the recipient can approve this payment');
      return;
    }

    if (!payment.isPending) {
      message('This payment has already been reviewed');
      return;
    }
    if (payment.method != PaymentMethod.cash && payment.transactionReference.isEmpty) {
      message('Wait for the private transaction reference to load before reviewing.');
      return;
    }

    setState(() {
      processing.add(payment.id);
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text('Approve Payment?'),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text('Sender: ${payment.sender}'),

              const SizedBox(height: 8),

              Text(
                'Amount: ${payment.currency} '
                '${money(payment.cents)}',
              ),

              const SizedBox(height: 8),

              Text('Method: ${payment.methodName}'),

              if (payment.transactionReference.isNotEmpty) ...[
                const SizedBox(height: 8),

                Text(
                  'Reference: '
                  '${payment.transactionReference}',
                ),
              ],

              const SizedBox(height: 16),

              const Text(
                'Approve only if you have actually received '
                'this payment. Approval will reduce the '
                'sender\'s outstanding debt.',
              ),
            ],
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

              child: const Text('Approve Payment'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final biometricAllowed = await BiometricService().authenticateIfEnabled(
        user.email,
        reason: 'Verify your identity before approving this payment',
      );
      if (!mounted) return;
      if (!biometricAllowed) {
        message('Biometric verification is required to approve this payment.');
        return;
      }

      final currentUser = ref.read(appUserProvider);

      if (currentUser == null ||
          currentUser.email != user.email) {
        message('Your login has changed');
        return;
      }

      final error = await ref.read(
        paymentsProvider.notifier,
      ).approvePayment(payment.id);

      if (!mounted) return;
      if (!mounted) return;
      if (error != null) {
        message(error);
        return;
      }

      if (!mounted) return;

      message(
        'Payment approved. Outstanding balances updated.',
      );

    } finally {
      if (mounted) {
        setState(() {
          processing.remove(payment.id);
        });
      }
    }
  }

  // ================= REJECT PAYMENT =================

  Future<void> rejectPayment(Payment payment) async {
    if (processing.contains(payment.id)) return;

    final user = ref.read(appUserProvider);

    if (user == null || user.memberKey != payment.receiver) {
      message('Only the recipient can reject this payment');
      return;
    }

    if (!payment.isPending) {
      message('This payment has already been reviewed');
      return;
    }
    if (payment.method != PaymentMethod.cash && payment.transactionReference.isEmpty) {
      message('Wait for the private transaction reference to load before reviewing.');
      return;
    }

    setState(() {
      processing.add(payment.id);
    });

    try {
      final formKey = GlobalKey<FormState>();

      String rejectionReason = '';

      final reason = await showDialog<String>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text('Reject Payment'),

          content: Form(
            key: formKey,

            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,

                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    'Payment from ${payment.sender}',
                  ),

                  const SizedBox(height: 8),

                  Text(
                    '${payment.currency} '
                    '${money(payment.cents)}',

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Please explain why you are '
                    'rejecting this payment.',
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    autofocus: true,

                    maxLines: 3,

                    maxLength: 200,

                    decoration: const InputDecoration(
                      labelText: 'Rejection Reason',

                      hintText:
                          'Payment not received, '
                          'incorrect reference, etc.',
                    ),

                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter a rejection reason';
                      }

                      return null;
                    },

                    onChanged: (value) {
                      rejectionReason = value;
                    },
                  ),
                ],
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),

              child: const Text('Cancel'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    Theme.of(dialogContext).colorScheme.error,

                foregroundColor:
                    Theme.of(dialogContext).colorScheme.onError,
              ),

              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(
                    dialogContext,
                    rejectionReason.trim(),
                  );
                }
              },

              child: const Text('Reject Payment'),
            ),
          ],
        ),
      );

      if (!mounted || reason == null) return;

      final biometricAllowed = await BiometricService().authenticateIfEnabled(
        user.email,
        reason: 'Verify your identity before rejecting this payment',
      );
      if (!mounted) return;
      if (!biometricAllowed) {
        message('Biometric verification is required to reject this payment.');
        return;
      }

      final currentUser = ref.read(appUserProvider);

      if (currentUser == null ||
          currentUser.email != user.email) {
        message('Your login has changed');
        return;
      }

      final error = await ref.read(
        paymentsProvider.notifier,
      ).rejectPayment(
        payment.id,
        reason,
      );

      if (!mounted) return;
      if (!mounted) return;
      if (error != null) {
        message(error);
        return;
      }

      if (!mounted) return;

      message(
        'Payment rejected. Outstanding debt is unchanged.',
      );

    } finally {
      if (mounted) {
        setState(() {
          processing.remove(payment.id);
        });
      }
    }
  }

  // ================= STATISTICS CARD =================

  Widget statisticCard(
    String label,
    int count,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),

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

              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              label,

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= INFORMATION ROW =================

  Widget informationRow(
    String label,
    String value, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 6,
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(label),
          ),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= STATUS CHIP =================

  Widget paymentStatus(Payment payment) {
    final color = statusColor(payment);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(
            statusIcon(payment),
            color: color,
            size: 15,
          ),

          const SizedBox(width: 5),

          Text(
            payment.statusName,

            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ================= PAYMENT CARD =================

  Widget paymentCard(
    Payment payment,
    BalanceCalculator calculator,
  ) {
    final colors = Theme.of(context).colorScheme;

    final expense = ref.watch(expensesProvider)
        .where((e) => e.id == payment.expenseId)
        .firstOrNull;

    final group = ref.watch(groupsProvider)
        .where((g) => g.id == payment.groupId)
        .firstOrNull;

    final busy = processing.contains(payment.id);

    final originalShare = expense == null
        ? 0
        : expense.shareFor(payment.sender);

    final remaining = expense == null
        ? 0
        : calculator.remainingShare(
            expense,
            payment.sender,
          );

    final validExpense = expense != null &&
        expense.groupId == payment.groupId &&
        expense.currency == payment.currency &&
        expense.payer == payment.receiver &&
        expense.people.contains(payment.sender);

    final canApprove = validExpense &&
        expense?.settled == false &&
        payment.cents > 0 &&
        payment.cents <= remaining;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // ================= SENDER INFORMATION =================

            Row(
              children: [
                CircleAvatar(
                  radius: 25,

                  backgroundColor:
                      colors.primaryContainer,

                  child: Text(
                    initials(payment.sender),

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
                        payment.sender,

                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        group?.name ?? 'Unknown Group',

                        style: Theme.of(context)
                            .textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                paymentStatus(payment),
              ],
            ),

            const SizedBox(height: 16),

            // ================= PAYMENT AMOUNT =================

            Text(
              '${payment.currency} '
              '${money(payment.cents)}',

              style: TextStyle(
                color: statusColor(payment),
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              formatDate(payment.createdAt),

              style: Theme.of(context)
                  .textTheme.bodySmall,
            ),

            const SizedBox(height: 12),

            const Divider(),

            // ================= PAYMENT INFORMATION =================

            informationRow(
              'Expense',

              expense?.title ?? 'Expense unavailable',
            ),

            informationRow(
              'Recipient',

              '${payment.receiver} (You)',
            ),

            informationRow(
              'Payment method',

              payment.methodName,
            ),

            if (payment.transactionReference.isNotEmpty)
              informationRow(
                'Transaction reference',

                payment.transactionReference,
              ),

            if (expense != null && validExpense) ...[
              informationRow(
                'Original share',

                '${expense.currency} '
                '${money(originalShare)}',
              ),

              informationRow(
                'Remaining debt',

                '${expense.currency} '
                '${money(remaining)}',

                color: remaining == 0
                    ? const Color(0xFF16A34A)
                    : colors.error,
              ),

              if (payment.isPending && canApprove)
                informationRow(
                  'Debt after approval',

                  '${expense.currency} '
                  '${money(remaining - payment.cents)}',

                  color: const Color(0xFF16A34A),
                ),
            ],

            if (payment.reviewedAt != null)
              informationRow(
                'Reviewed on',

                formatDate(payment.reviewedAt!),
              ),

            // ================= PAYMENT NOTE =================

            if (payment.note.isNotEmpty) ...[
              const SizedBox(height: 12),

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Payment Note',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(payment.note),
                  ],
                ),
              ),
            ],

            // ================= REJECTION INFORMATION =================

            if (payment.isRejected &&
                payment.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 12),

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: colors.errorContainer,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Rejection Reason',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,

                        color: colors.onErrorContainer,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      payment.rejectionReason,

                      style: TextStyle(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ================= VIEW EXPENSE =================

            if (expense != null) ...[
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,

                child: OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => context.push(
                            '/detail/${payment.expenseId}',
                          ),

                  icon: const Icon(
                    Icons.receipt_long_outlined,
                  ),

                  label: const Text('View Expense'),
                ),
              ),
            ],

            // ================= APPROVAL ACTIONS =================

            if (payment.isPending) ...[
              const SizedBox(height: 12),

              const Divider(),

              if (!canApprove)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),

                  child: Text(
                    'This payment cannot currently be approved '
                    'because the expense or debt has changed.',

                    style: TextStyle(
                      color: colors.error,
                      fontSize: 12,
                    ),
                  ),
                ),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.error,
                      ),

                      onPressed: busy
                          ? null
                          : () => rejectPayment(payment),

                      icon: const Icon(
                        Icons.close,
                      ),

                      label: const Text('Reject'),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF16A34A),

                        foregroundColor: Colors.white,
                      ),

                      onPressed: busy || !canApprove
                          ? null
                          : () => approvePayment(payment),

                      icon: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,

                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.check),

                      label: const Text('Approve'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Text(
                'Approve only after confirming that you '
                'have received the actual payment.',

                style: TextStyle(
                  fontSize: 11,
                ),

                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= EMPTY STATE =================

  Widget emptyState(bool hasPayments) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(28),

      child: Column(
        children: [
          Icon(
            hasPayments
                ? Icons.search_off
                : Icons.inbox_outlined,

            size: 65,

            color: colors.outline,
          ),

          const SizedBox(height: 16),

          Text(
            search.trim().isNotEmpty
                ? 'No matching payments'
                : selectedFilter == 'Pending'
                    ? 'No pending payments'
                    : selectedFilter == 'Approved'
                        ? 'No approved payments'
                        : selectedFilter == 'Rejected'
                            ? 'No rejected payments'
                            : 'No received payments',

            style: Theme.of(context)
                .textTheme.titleLarge,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          Text(
            search.trim().isNotEmpty
                ? 'Try changing your search.'
                : 'Payment records matching this '
                    'filter will appear here.',

            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final allPayments = ref.watch(paymentsProvider);

    final calculator = ref.watch(
      balanceCalculatorProvider,
    );

    final expenses = ref.watch(expensesProvider);

    final groups = ref.watch(groupsProvider);

    final colors = Theme.of(context).colorScheme;

    // ================= LOGIN VALIDATION =================

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Payment Approvals'),
        ),

        body: ScreenBody(
          children: [
            const SizedBox(height: 40),

            const Icon(
              Icons.lock_outline,
              size: 60,
            ),

            const Center(
              child: Text(
                'Please log in to review payments.',
              ),
            ),

            PrimaryButton(
              label: 'Go to Login',

              onPressed: () => context.go('/'),
            ),
          ],
        ),
      );
    }

    // Only show payments received by the current user.

    final received = allPayments.where(
      (payment) => payment.receiver == user.memberKey,
    ).toList()
      ..sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

    final pendingCount = received.where(
      (p) => p.isPending,
    ).length;

    final approvedCount = received.where(
      (p) => p.isApproved,
    ).length;

    final rejectedCount = received.where(
      (p) => p.isRejected,
    ).length;

    final query = search.trim().toLowerCase();

    // ================= FILTER PAYMENTS =================

    final visiblePayments = received.where((payment) {
      final matchesFilter =
          selectedFilter == 'All' ||
          (selectedFilter == 'Pending' &&
              payment.isPending) ||
          (selectedFilter == 'Approved' &&
              payment.isApproved) ||
          (selectedFilter == 'Rejected' &&
              payment.isRejected);

      final expenseName = expenses
              .where(
                (e) => e.id == payment.expenseId,
              )
              .firstOrNull
              ?.title ??
          '';

      final groupName = groups
              .where(
                (g) => g.id == payment.groupId,
              )
              .firstOrNull
              ?.name ??
          '';

      final matchesSearch =
          payment.sender.toLowerCase().contains(query) ||
          payment.methodName.toLowerCase().contains(query) ||
          payment.transactionReference
              .toLowerCase()
              .contains(query) ||
          expenseName.toLowerCase().contains(query) ||
          groupName.toLowerCase().contains(query);

      return matchesFilter && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Approvals'),

        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),

            child: Badge(
              isLabelVisible: pendingCount > 0,

              label: Text('$pendingCount'),

              child: const Icon(
                Icons.notifications_outlined,
              ),
            ),
          ),
        ],
      ),

      body: ScreenBody(
        children: [

          // ================= HEADER =================

          Text(
            'Received Payments',

            style: Theme.of(context)
                .textTheme.headlineSmall
                ?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Review payment requests submitted '
            'by your group members.',
          ),

          const SizedBox(height: 16),

          // ================= OVERVIEW STATISTICS =================

          Row(
            children: [
              Expanded(
                child: statisticCard(
                  'Pending',

                  pendingCount,

                  Icons.schedule,

                  const Color(0xFFD97706),
                ),
              ),

              Expanded(
                child: statisticCard(
                  'Approved',

                  approvedCount,

                  Icons.check_circle_outline,

                  const Color(0xFF16A34A),
                ),
              ),

              Expanded(
                child: statisticCard(
                  'Rejected',

                  rejectedCount,

                  Icons.cancel_outlined,

                  colors.error,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ================= APPROVAL INSTRUCTIONS =================

          const AppCard(
            title: 'Recipient Approval',

            subtitle:
                'Approved payments reduce outstanding debt '
                'automatically. Rejected payments leave '
                'outstanding debt unchanged.',

            icon: Icons.verified_user_outlined,
          ),

          const SizedBox(height: 16),

          // ================= SEARCH =================

          const SectionTitle(
            title: 'Payment Requests',
          ),

          TextField(
            decoration: InputDecoration(
              hintText: 'Search sender, expense or reference...',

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

          // ================= FILTERS =================

          Wrap(
            spacing: 8,

            runSpacing: 8,

            children: [
              for (final filter in [
                'All',
                'Pending',
                'Approved',
                'Rejected',
              ])
                ChoiceChip(
                  label: Text(filter),

                  selected: selectedFilter == filter,

                  onSelected: (_) {
                    setState(() {
                      selectedFilter = filter;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 16),

          // ================= PAYMENT LIST =================

          if (visiblePayments.isEmpty)
            emptyState(received.isNotEmpty),

          for (final payment in visiblePayments)
            paymentCard(
              payment,
              calculator,
            ),

          const SizedBox(height: 20),

          const Center(
            child: Text(
              'Payment approval records your acknowledgment '
              'of receiving money. It does not independently '
              'verify bank or mobile wallet transactions.',

              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
