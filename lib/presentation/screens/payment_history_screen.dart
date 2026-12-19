
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/payment.dart';
import '../../data/payment_provider.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class PaymentHistoryScreen extends ConsumerStatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  ConsumerState<PaymentHistoryScreen> createState() =>
      _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState
    extends ConsumerState<PaymentHistoryScreen> {

  String selectedDirection = 'All';

  String selectedStatus = 'All';

  String selectedCurrency = 'PKR';

  String search = '';

  bool hideAmounts = false;

  // ================= HELPER FUNCTIONS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  String displayMoney(int cents) {
    return hideAmounts ? '••••••' : money(cents);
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

  IconData methodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.jazzCash:
        return Icons.phone_android;

      case PaymentMethod.easyPaisa:
        return Icons.account_balance_wallet_outlined;

      case PaymentMethod.cash:
        return Icons.payments_outlined;

      case PaymentMethod.bankTransfer:
        return Icons.account_balance_outlined;
    }
  }

  // ================= COPY TRANSACTION REFERENCE =================

  Future<void> copyReference(String reference) async {
    if (reference.trim().isEmpty) return;

    await Clipboard.setData(
      ClipboardData(text: reference),
    );

    if (!mounted) return;

    message('Transaction reference copied');
  }

  // ================= COPY PAYMENT HISTORY =================

  Future<void> copyHistory(
    List<Payment> payments,
    String userName,
  ) async {
    if (hideAmounts) {
      message('Show payment amounts before copying');
      return;
    }

    final lines = <String>[
      'Expense Splitter - Payment History',
      'User: $userName',
      '',
    ];

    if (payments.isEmpty) {
      lines.add('No matching payment records.');
    }

    for (final payment in payments) {
      lines.add(
        payment.sender == userName
            ? 'Sent to ${payment.receiver}'
            : 'Received from ${payment.sender}',
      );

      lines.add(
        'Amount: ${payment.currency} '
        '${money(payment.cents)}',
      );

      lines.add(
        'Method: ${payment.methodName}',
      );

      lines.add(
        'Status: ${payment.statusName}',
      );

      lines.add(
        'Date: ${formatDate(payment.createdAt)}',
      );

      if (payment.transactionReference.isNotEmpty) {
        lines.add(
          'Reference: ${payment.transactionReference}',
        );
      }

      if (payment.note.isNotEmpty) {
        lines.add(
          'Note: ${payment.note}',
        );
      }

      if (payment.reviewedAt != null) {
        lines.add(
          'Reviewed: ${formatDate(payment.reviewedAt!)}',
        );
      }

      if (payment.rejectionReason.isNotEmpty) {
        lines.add(
          'Rejection reason: ${payment.rejectionReason}',
        );
      }

      lines.add('');
      lines.add('-----------------------------');
      lines.add('');
    }

    await Clipboard.setData(
      ClipboardData(text: lines.join('\n')),
    );

    if (!mounted) return;

    message('Payment history copied');
  }

  // ================= OVERVIEW VALUE =================

  Widget overviewValue(
    String title,
    int cents,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          title,

          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          displayMoney(cents),

          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ================= PAYMENT OVERVIEW =================

  Widget overviewCard(
    List<Payment> payments,
    String userName,
    List<String> currencies,
    String activeCurrency,
  ) {
    final approvedSent = payments
        .where(
          (p) =>
              p.sender == userName &&
              p.isApproved &&
              p.currency == activeCurrency,
        )
        .fold<int>(
          0,
          (sum, p) => sum + p.cents,
        );

    final approvedReceived = payments
        .where(
          (p) =>
              p.receiver == userName &&
              p.isApproved &&
              p.currency == activeCurrency,
        )
        .fold<int>(
          0,
          (sum, p) => sum + p.cents,
        );

    final pendingSent = payments
        .where(
          (p) =>
              p.sender == userName &&
              p.isPending &&
              p.currency == activeCurrency,
        )
        .fold<int>(
          0,
          (sum, p) => sum + p.cents,
        );

    final pendingReceived = payments
        .where(
          (p) =>
              p.receiver == userName &&
              p.isPending &&
              p.currency == activeCurrency,
        )
        .fold<int>(
          0,
          (sum, p) => sum + p.cents,
        );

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
                  'Payment Overview',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              IconButton(
                tooltip: hideAmounts
                    ? 'Show amounts'
                    : 'Hide amounts',

                icon: Icon(
                  hideAmounts
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,

                  color: Colors.white,
                ),

                onPressed: () {
                  setState(() {
                    hideAmounts = !hideAmounts;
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
                    (currency) {
                      return DropdownMenuItem(
                        value: currency,

                        child: Text(currency),
                      );
                    },
                  ).toList(),

                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedCurrency = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: overviewValue(
                  'Approved sent',
                  approvedSent,
                  const Color(0xFFFFB4AB),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: overviewValue(
                  'Approved received',
                  approvedReceived,
                  const Color(0xFF86EFAC),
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
                child: overviewValue(
                  'Pending sent',
                  pendingSent,
                  const Color(0xFFFFD580),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: overviewValue(
                  'Pending received',
                  pendingReceived,
                  const Color(0xFFFFD580),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Only approved payments reduce '
            'outstanding debts.',

            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ================= STATISTICS =================

  Widget statisticCard(
    String title,
    int count,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 8,
        ),

        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 26,
            ),

            const SizedBox(height: 8),

            Text(
              '$count',

              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,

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
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(label),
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

  // ================= STATUS CHIP =================

  Widget statusChip(Payment payment) {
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

  // ================= PAYMENT DETAILS SHEET =================

  Future<void> showPaymentDetails(
    Payment payment,
    String userName,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,

      isScrollControlled: true,

      showDragHandle: true,

      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, child) {

            final current = sheetRef.watch(
              paymentsProvider,
            ).where(
              (p) => p.id == payment.id,
            ).firstOrNull;

            final activeUser = sheetRef.watch(
              appUserProvider,
            );

            if (current == null ||
                activeUser == null ||
                activeUser.name != userName ||
                (current.sender != userName &&
                    current.receiver != userName)) {
              return const SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(24),

                  child: Text(
                    'Payment record is unavailable.',
                  ),
                ),
              );
            }

            final expense = sheetRef.watch(
              expensesProvider,
            ).where(
              (e) => e.id == current.expenseId,
            ).firstOrNull;

            final group = sheetRef.watch(
              groupsProvider,
            ).where(
              (g) => g.id == current.groupId,
            ).firstOrNull;

            final colors = Theme.of(context).colorScheme;

            final isSent = current.sender == userName;

            final validExpense = expense != null &&
                expense.groupId == current.groupId &&
                expense.currency == current.currency &&
                expense.payer == current.receiver &&
                expense.people.contains(current.sender);

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 38,

                        backgroundColor:
                            colors.primaryContainer,

                        child: Icon(
                          statusIcon(current),

                          color: statusColor(current),

                          size: 40,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: Text(
                        'Payment Details',

                        style: Theme.of(context)
                            .textTheme.headlineSmall,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Center(
                      child: Text(
                        '${current.currency} '
                        '${displayMoney(current.cents)}',

                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Center(
                      child: statusChip(current),
                    ),

                    const SizedBox(height: 20),

                    const Divider(),

                    informationRow(
                      'Payment ID',
                      '#${current.id}',
                    ),

                    informationRow(
                      'Direction',
                      isSent ? 'Sent' : 'Received',
                    ),

                    informationRow(
                      'Sender',
                      current.sender,
                    ),

                    informationRow(
                      'Recipient',
                      current.receiver,
                    ),

                    informationRow(
                      'Group',
                      group?.name ?? 'Group unavailable',
                    ),

                    informationRow(
                      'Expense',

                      validExpense
                          ? expense!.title
                          : 'Original expense unavailable',
                    ),

                    informationRow(
                      'Payment method',
                      current.methodName,
                    ),

                    informationRow(
                      'Submitted on',
                      formatDate(current.createdAt),
                    ),

                    if (current.reviewedAt != null)
                      informationRow(
                        'Reviewed on',
                        formatDate(current.reviewedAt!),
                      ),

                    if (current.transactionReference.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: informationRow(
                              'Transaction reference',
                              current.transactionReference,
                            ),
                          ),

                          IconButton(
                            tooltip: 'Copy reference',

                            icon: const Icon(
                              Icons.copy_outlined,
                            ),

                            onPressed: () {
                              copyReference(
                                current.transactionReference,
                              );
                            },
                          ),
                        ],
                      ),

                    if (current.note.isNotEmpty) ...[
                      const SizedBox(height: 12),

                      const SectionTitle(
                        title: 'Payment Note',
                      ),

                      Text(current.note),
                    ],

                    if (current.isRejected &&
                        current.rejectionReason.isNotEmpty) ...[
                      const SizedBox(height: 12),

                      Container(
                        width: double.infinity,

                        padding: const EdgeInsets.all(14),

                        decoration: BoxDecoration(
                          color: colors.errorContainer,

                          borderRadius:
                              BorderRadius.circular(12),
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            Text(
                              'Rejection Reason',

                              style: TextStyle(
                                color: colors.onErrorContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Text(
                              current.rejectionReason,

                              style: TextStyle(
                                color: colors.onErrorContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    if (current.isPending)
                      const AppCard(
                        title: 'Awaiting Approval',

                        subtitle:
                            'This payment has not reduced '
                            'outstanding debt yet.',

                        icon: Icons.schedule,
                      ),

                    if (current.isApproved)
                      const AppCard(
                        title: 'Payment Approved',

                        subtitle:
                            'This payment has been recorded '
                            'as approved by the recipient.',

                        icon: Icons.check_circle_outline,
                      ),

                    if (current.isRejected)
                      const AppCard(
                        title: 'Payment Rejected',

                        subtitle:
                            'This payment does not reduce '
                            'the outstanding debt.',

                        icon: Icons.cancel_outlined,
                      ),

                    const SizedBox(height: 16),

                    if (validExpense)
                      SizedBox(
                        width: double.infinity,

                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(
                              sheetContext,
                              '/detail/${current.expenseId}',
                            );
                          },

                          icon: const Icon(
                            Icons.receipt_long_outlined,
                          ),

                          label: const Text('View Expense'),
                        ),
                      ),

                    if (!isSent && current.isPending) ...[
                      const SizedBox(height: 8),

                      PrimaryButton(
                        label: 'Review Payment',

                        onPressed: () {
                          Navigator.pop(
                            sheetContext,
                            '/payment-approvals',
                          );
                        },
                      ),
                    ],

                    const SizedBox(height: 8),

                    SizedBox(
                      width: double.infinity,

                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                        },

                        child: const Text('Close'),
                      ),
                    ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || action == null) return;

    context.push(action);
  }

  // ================= PAYMENT CARD =================

  Widget paymentCard(
    Payment payment,
    String userName,
  ) {
    final colors = Theme.of(context).colorScheme;

    final isSent = payment.sender == userName;

    final person = isSent
        ? payment.receiver
        : payment.sender;

    final expense = ref.watch(expensesProvider)
        .where((e) => e.id == payment.expenseId)
        .firstOrNull;

    final group = ref.watch(groupsProvider)
        .where((g) => g.id == payment.groupId)
        .firstOrNull;

    final directionColor = isSent
        ? colors.error
        : const Color(0xFF16A34A);

    final validExpense = expense != null &&
        expense.groupId == payment.groupId &&
        expense.currency == payment.currency &&
        expense.payer == payment.receiver &&
        expense.people.contains(payment.sender);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),

        onTap: () {
          showPaymentDetails(
            payment,
            userName,
          );
        },

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,

                    backgroundColor:
                        directionColor.withValues(
                          alpha: 0.12,
                        ),

                    child: Icon(
                      isSent
                          ? Icons.arrow_outward
                          : Icons.call_received,

                      color: directionColor,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        Text(
                          isSent
                              ? 'To $person'
                              : 'From $person',

                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          validExpense
                              ? expense!.title
                              : 'Expense unavailable',

                          style: Theme.of(context)
                              .textTheme.bodySmall,
                        ),

                        Text(
                          group?.name ?? 'Unknown Group',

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
                          '${payment.currency} '
                          '${displayMoney(payment.cents)}',

                          textAlign: TextAlign.end,

                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,

                            color: directionColor,
                          ),
                        ),

                        Text(
                          isSent ? 'Sent' : 'Received',

                          style: TextStyle(
                            color: colors.outline,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Divider(),

              Row(
                children: [
                  Icon(
                    methodIcon(payment.method),

                    color: colors.primary,

                    size: 20,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      payment.methodName,
                    ),
                  ),

                  statusChip(payment),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                formatDate(payment.createdAt),

                style: Theme.of(context)
                    .textTheme.bodySmall,
              ),

              if (payment.transactionReference.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(
                    top: 6,
                  ),

                  child: Text(
                    'Reference: '
                    '${payment.transactionReference}',

                    maxLines: 2,

                    overflow: TextOverflow.ellipsis,

                    style: Theme.of(context)
                        .textTheme.bodySmall,
                  ),
                ),

              if (payment.isRejected &&
                  payment.rejectionReason.isNotEmpty) ...[
                const SizedBox(height: 12),

                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(10),

                  decoration: BoxDecoration(
                    color: colors.errorContainer,

                    borderRadius:
                        BorderRadius.circular(10),
                  ),

                  child: Text(
                    'Reason: ${payment.rejectionReason}',

                    maxLines: 3,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      color: colors.onErrorContainer,

                      fontSize: 12,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        showPaymentDetails(
                          payment,
                          userName,
                        );
                      },

                      icon: const Icon(
                        Icons.info_outline,
                      ),

                      label: const Text('View Details'),
                    ),
                  ),

                  if (!isSent && payment.isPending) ...[
                    const SizedBox(width: 8),

                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          context.push(
                            '/payment-approvals',
                          );
                        },

                        icon: const Icon(
                          Icons.fact_check_outlined,
                        ),

                        label: const Text('Review'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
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
                : Icons.history_outlined,

            size: 64,

            color: colors.outline,
          ),

          const SizedBox(height: 12),

          Text(
            hasPayments
                ? 'No matching payments'
                : 'No payment history yet',

            style: Theme.of(context)
                .textTheme.titleLarge,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          Text(
            hasPayments
                ? 'Try changing your filters or search.'
                : 'Your sent and received payments '
                    'will appear here.',

            textAlign: TextAlign.center,
          ),

          if (hasPayments) ...[
            const SizedBox(height: 12),

            TextButton(
              onPressed: () {
                setState(() {
                  selectedDirection = 'All';

                  selectedStatus = 'All';

                  selectedCurrency = 'PKR';

                  search = '';
                });
              },

              child: const Text('Reset Filters'),
            ),
          ],
        ],
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final allPayments = ref.watch(paymentsProvider);

    final expenses = ref.watch(expensesProvider);

    final groups = ref.watch(groupsProvider);

    final colors = Theme.of(context).colorScheme;

    // ================= LOGIN VALIDATION =================

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Payment History'),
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
                'Please log in to view payment history.',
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

    // Only display the current user's payments.

    final myPayments = allPayments.where(
      (p) =>
          p.sender == user.memberKey ||
          p.receiver == user.memberKey,
    ).toList()
      ..sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

    final currencies = <String>{
      'PKR',
      ...myPayments.map((p) => p.currency),
    }.toList();

    final activeCurrency =
        currencies.contains(selectedCurrency)
            ? selectedCurrency
            : 'PKR';

    final currencyPayments = myPayments.where(
      (p) => p.currency == activeCurrency,
    ).toList();

    final pendingCount = currencyPayments.where(
      (p) => p.isPending,
    ).length;

    final approvedCount = currencyPayments.where(
      (p) => p.isApproved,
    ).length;

    final rejectedCount = currencyPayments.where(
      (p) => p.isRejected,
    ).length;

    final awaitingMyApproval = myPayments.where(
      (p) =>
          p.receiver == user.memberKey &&
          p.isPending,
    ).length;

    final query = search.trim().toLowerCase();

    // ================= SEARCH AND FILTERS =================

    final visiblePayments = currencyPayments.where(
      (payment) {
        final matchesDirection =
            selectedDirection == 'All' ||
            (selectedDirection == 'Sent' &&
                payment.sender == user.memberKey) ||
            (selectedDirection == 'Received' &&
                payment.receiver == user.memberKey);

        final matchesStatus =
            selectedStatus == 'All' ||
            (selectedStatus == 'Pending' &&
                payment.isPending) ||
            (selectedStatus == 'Approved' &&
                payment.isApproved) ||
            (selectedStatus == 'Rejected' &&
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
            payment.receiver.toLowerCase().contains(query) ||
            payment.methodName.toLowerCase().contains(query) ||
            payment.transactionReference
                .toLowerCase()
                .contains(query) ||
            expenseName.toLowerCase().contains(query) ||
            groupName.toLowerCase().contains(query);

        return matchesDirection &&
            matchesStatus &&
            matchesSearch;
      },
    ).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment History'),

        actions: [
          IconButton(
            tooltip: 'Copy filtered history',

            icon: const Icon(
              Icons.copy_outlined,
            ),

            onPressed: hideAmounts
                ? null
                : () => copyHistory(
                      visiblePayments,
                      user.memberKey,
                    ),
          ),

          IconButton(
            tooltip: 'Payment Approvals',

            onPressed: () {
              context.push('/payment-approvals');
            },

            icon: Badge(
              isLabelVisible: awaitingMyApproval > 0,

              label: Text(
                awaitingMyApproval > 99
                    ? '99+'
                    : '$awaitingMyApproval',
              ),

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
            'Your Payment Activity',

            style: Theme.of(context)
                .textTheme.headlineSmall
                ?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Track all your sent and received payments.',
          ),

          const SizedBox(height: 16),

          // ================= OVERVIEW CARD =================

          overviewCard(
            myPayments,
            user.memberKey,
            currencies,
            activeCurrency,
          ),

          const SizedBox(height: 16),

          // ================= STATISTICS =================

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

          // ================= APPROVAL SHORTCUT =================

          if (awaitingMyApproval > 0) ...[
            Card(
              color: colors.tertiaryContainer,

              child: ListTile(
                leading: Icon(
                  Icons.notifications_active_outlined,

                  color: colors.onTertiaryContainer,
                ),

                title: Text(
                  '$awaitingMyApproval payment request(s)',

                  style: TextStyle(
                    color: colors.onTertiaryContainer,

                    fontWeight: FontWeight.bold,
                  ),
                ),

                subtitle: Text(
                  'Awaiting your approval',

                  style: TextStyle(
                    color: colors.onTertiaryContainer,
                  ),
                ),

                trailing: Icon(
                  Icons.chevron_right,

                  color: colors.onTertiaryContainer,
                ),

                onTap: () {
                  context.push('/payment-approvals');
                },
              ),
            ),

            const SizedBox(height: 16),
          ],

          // ================= PAYMENT DIRECTION =================

          const SectionTitle(
            title: 'Transactions',
          ),

          Wrap(
            spacing: 8,

            runSpacing: 8,

            children: [
              for (final direction in [
                'All',
                'Sent',
                'Received',
              ])
                ChoiceChip(
                  avatar: Icon(
                    direction == 'Sent'
                        ? Icons.arrow_outward
                        : direction == 'Received'
                            ? Icons.call_received
                            : Icons.swap_vert,

                    size: 18,
                  ),

                  label: Text(direction),

                  selected:
                      selectedDirection == direction,

                  onSelected: (_) {
                    setState(() {
                      selectedDirection = direction;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 12),

          // ================= SEARCH =================

          TextFormField(
            key: ValueKey(search.isEmpty),

            initialValue: search,

            decoration: InputDecoration(
              hintText:
                  'Search person, expense or reference...',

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

          // ================= PAYMENT STATUS FILTER =================

          Wrap(
            spacing: 8,

            runSpacing: 8,

            children: [
              for (final status in [
                'All',
                'Pending',
                'Approved',
                'Rejected',
              ])
                ChoiceChip(
                  label: Text(status),

                  selected:
                      selectedStatus == status,

                  onSelected: (_) {
                    setState(() {
                      selectedStatus = status;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            '${visiblePayments.length} payment record(s)',

            style: Theme.of(context)
                .textTheme.bodySmall,
          ),

          const SizedBox(height: 8),

          // ================= PAYMENT LIST =================

          if (visiblePayments.isEmpty)
            emptyState(myPayments.isNotEmpty),

          for (final payment in visiblePayments)
            paymentCard(
              payment,
              user.memberKey,
            ),

          const SizedBox(height: 20),

          // ================= COPY HISTORY =================

          PrimaryButton(
            label: 'Copy Payment History',

            onPressed: () {
              copyHistory(
                visiblePayments,
                user.memberKey,
              );
            },
          ),

          const SizedBox(height: 12),

          const Center(
            child: Text(
              'Payment records represent submitted and '
              'reviewed payment information. They are not '
              'independently verified bank transactions.',

              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
