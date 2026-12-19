
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/expense.dart';
import '../../data/providers.dart';
import '../../data/payment_provider.dart';

import 'app_card.dart';

// ================= DELETE CONFIRMATION =================

Future<bool> confirmDelete(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Delete this expense?'),
          content: const Text(
            'Are you sure you want to delete this expense?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;
}

// ================= PROTECTION MESSAGE =================

void showExpenseProtected(
  ScaffoldMessengerState messenger,
) {
  messenger.showSnackBar(
    const SnackBar(
      content: Text(
        'This expense contains payment history or you are not the admin '
        'and cannot be modified.',
      ),
    ),
  );
}

// ================= DELETE EXPENSE =================

Future<bool> deleteExpense(
  ScaffoldMessengerState messenger, ExpensesNotifier notifier, Expense e,
) async {
  if (!notifier.canModifyExpense(e.id)) {
    showExpenseProtected(messenger);
    return false;
  }
  try {
    await notifier.remove(e.id);
    if (!messenger.mounted) return true;
    messenger.showSnackBar(SnackBar(
      content: const Text('Expense deleted'),
      action: SnackBarAction(label: 'Undo', onPressed: () async {
        try {
          await notifier.restore(e);
        } catch (error) {
          if (messenger.mounted) messenger.showSnackBar(SnackBar(content: Text('Could not restore: $error')));
        }
      }),
    ));
    return true;
  } catch (error) {
    if (messenger.mounted) messenger.showSnackBar(SnackBar(content: Text('Could not delete: $error')));
    return false;
  }
}

// ================= EXPENSE TILE =================

class ExpenseTile extends ConsumerWidget {
  final Expense expense;
  final ExpensesNotifier notifier;

  const ExpenseTile({
    super.key,
    required this.expense,
    required this.notifier,
  });

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final payments = ref.watch(paymentsProvider);

    // Check whether the expense has active payments
    final isProtected = payments.any(
      (p) => p.expenseId == expense.id,
    );

    final theme = Theme.of(context);

    // Expense card
    final expenseCard = AppCard(
      title: expense.title,

      subtitle: isProtected
          ? '${expense.amount} · ${expense.payer} · Protected'
          : '${expense.amount} · ${expense.payer}',

      icon: isProtected
          ? Icons.lock_outline
          : expense.settled
              ? Icons.check_circle
              : Icons.receipt_long,

      onTap: () {
        context.push('/detail/${expense.id}');
      },
    );

    // Protected expenses cannot be swiped to delete
    if (isProtected || !notifier.isAdmin(expense.groupId)) {
      return expenseCard;
    }

    // Normal expenses support swipe-to-delete
    return Dismissible(
      key: ValueKey(expense.id),

      direction: DismissDirection.endToStart,

      background: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(
          Icons.delete_outline,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),

      confirmDismiss: (_) async {
        if (!notifier.canModifyExpense(expense.id)) {
          showExpenseProtected(
            ScaffoldMessenger.of(context),
          );

          return false;
        }

        final confirmed = await confirmDelete(context);

        if (!context.mounted || !confirmed) {
          return false;
        }

        // Recheck protection after confirmation
        if (!notifier.canModifyExpense(expense.id)) {
          showExpenseProtected(
            ScaffoldMessenger.of(context),
          );

          return false;
        }

        await deleteExpense(ScaffoldMessenger.of(context), notifier, expense);
        return false;
      },

      child: expenseCard,
    );
  }
}
