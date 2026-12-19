
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'expense.dart';
import 'payment.dart';
import 'providers.dart';
import 'payment_provider.dart';

// ================= BALANCE CALCULATOR =================

class BalanceCalculator {
  final List<Expense> expenses;
  final List<Payment> payments;

  const BalanceCalculator({
    required this.expenses,
    required this.payments,
  });

  // ================= APPROVED PAYMENTS =================

  int approvedAmount(
    Expense expense,
    String person,
  ) {
    return payments.where(
      (p) =>
          p.expenseId == expense.id &&
          p.groupId == expense.groupId &&
          p.currency == expense.currency &&
          p.receiver == expense.payer &&
          p.sender == person &&
          p.isApproved,
    ).fold<int>(
      0,
      (sum, p) => sum + p.cents,
    );
  }

  // ================= PENDING PAYMENTS =================

  int pendingAmount(
    Expense expense,
    String person,
  ) {
    return payments.where(
      (p) =>
          p.expenseId == expense.id &&
          p.groupId == expense.groupId &&
          p.currency == expense.currency &&
          p.receiver == expense.payer &&
          p.sender == person &&
          p.isPending,
    ).fold<int>(
      0,
      (sum, p) => sum + p.cents,
    );
  }

  // ================= REMAINING SHARE =================

  int remainingShare(
    Expense expense,
    String person,
  ) {
    // Payer does not owe money to themselves
    if (person == expense.payer) return 0;

    // Manually settled expenses have no debt
    if (expense.settled) return 0;

    final originalShare = expense.shareFor(person);

    final paid = approvedAmount(
      expense,
      person,
    );

    final remaining = originalShare - paid;

    return remaining > 0 ? remaining : 0;
  }

  // ================= AVAILABLE PAYMENT =================

  int availableToPay(
    Expense expense,
    String person,
  ) {
    final remaining = remainingShare(
      expense,
      person,
    );

    final pending = pendingAmount(
      expense,
      person,
    );

    if (pending > 0) return 0;
    final available = remaining;

    return available > 0 ? available : 0;
  }

  // ================= ORIGINAL DEBT =================

  int originalDebt(Expense expense) {
    return expense.cents -
        expense.shareFor(expense.payer);
  }

  // ================= TOTAL OUTSTANDING =================

  int outstandingAmount(Expense expense) {
    int total = 0;

    for (final person in expense.people) {
      total += remainingShare(
        expense,
        person,
      );
    }

    return total;
  }

  // ================= APPROVED TOTAL =================

  int totalApproved(Expense expense) {
    int total = 0;

    for (final person in expense.people) {
      if (person == expense.payer) continue;

      final paid = approvedAmount(
        expense,
        person,
      );

      final share = expense.shareFor(person);

      total += paid > share ? share : paid;
    }

    return total;
  }

  // ================= PENDING TOTAL =================

  int totalPending(Expense expense) {
    int total = 0;

    for (final person in expense.people) {
      if (person == expense.payer) continue;

      total += pendingAmount(
        expense,
        person,
      );
    }

    return total;
  }

  // ================= FULLY SETTLED =================

  bool isFullySettled(Expense expense) {
    return outstandingAmount(expense) == 0;
  }

  // ================= PAYMENT PROGRESS =================

  double paymentProgress(Expense expense) {
    final debt = originalDebt(expense);

    if (debt <= 0) return 1.0;

    final cleared = debt -
        outstandingAmount(expense);

    return (cleared / debt)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  // ================= PERSONAL BALANCES =================

  Map<String, PersonalBalance> personalBalances(
    String person, {
    int? groupId,
  }) {
    final result = <String, PersonalBalance>{};

    final items = expenses.where(
      (e) => groupId == null || e.groupId == groupId,
    );

    for (final expense in items) {
      final previous =
          result[expense.currency] ??
          const PersonalBalance();

      int owe = previous.owe;
      int owed = previous.owed;

      if (expense.payer == person) {
        // Money other members still owe this person

        for (final participant in expense.people) {
          if (participant == person) continue;

          owed += remainingShare(
            expense,
            participant,
          );
        }
      } else {
        // Money this person still owes the payer

        owe += remainingShare(
          expense,
          person,
        );
      }

      result[expense.currency] = PersonalBalance(
        owe: owe,
        owed: owed,
      );
    }

    return result;
  }

  // ================= GROUP NET BALANCES =================

  Map<String, Map<String, int>> netBalances({
    int? groupId,
  }) {
    final result = <String, Map<String, int>>{};

    final items = expenses.where(
      (e) => groupId == null || e.groupId == groupId,
    );

    for (final expense in items) {
      final balances = result.putIfAbsent(
        expense.currency,
        () => {},
      );

      balances.putIfAbsent(
        expense.payer,
        () => 0,
      );

      for (final person in expense.people) {
        balances.putIfAbsent(
          person,
          () => 0,
        );

        if (person == expense.payer) continue;

        final remaining = remainingShare(
          expense,
          person,
        );

        // Participant owes money
        balances[person] =
            balances[person]! - remaining;

        // Payer receives money
        balances[expense.payer] =
            balances[expense.payer]! + remaining;
      }
    }

    return result;
  }

  // ================= DIRECT DEBTS =================

  List<OutstandingDebt> debtsFor(
    String person, {
    int? groupId,
  }) {
    final result = <OutstandingDebt>[];

    final items = expenses.where(
      (e) => groupId == null || e.groupId == groupId,
    );

    for (final expense in items) {
      if (expense.payer == person) {
        for (final participant in expense.people) {
          if (participant == person) continue;

          final remaining = remainingShare(
            expense,
            participant,
          );

          if (remaining <= 0) continue;

          result.add(
            OutstandingDebt(
              expenseId: expense.id,
              groupId: expense.groupId,
              expenseTitle: expense.title,
              sender: participant,
              receiver: person,
              currency: expense.currency,
              cents: remaining,
            ),
          );
        }
      } else {
        final remaining = remainingShare(
          expense,
          person,
        );

        if (remaining <= 0) continue;

        result.add(
          OutstandingDebt(
            expenseId: expense.id,
            groupId: expense.groupId,
            expenseTitle: expense.title,
            sender: person,
            receiver: expense.payer,
            currency: expense.currency,
            cents: remaining,
          ),
        );
      }
    }

    return result;
  }
}

// ================= OUTSTANDING DEBT MODEL =================

class OutstandingDebt {
  final int expenseId;
  final int groupId;

  final String expenseTitle;
  final String sender;
  final String receiver;
  final String currency;

  final int cents;

  const OutstandingDebt({
    required this.expenseId,
    required this.groupId,
    required this.expenseTitle,
    required this.sender,
    required this.receiver,
    required this.currency,
    required this.cents,
  });

  String get amount =>
      '$currency ${(cents / 100).toStringAsFixed(2)}';
}

// ================= REACTIVE CALCULATOR PROVIDER =================

final balanceCalculatorProvider =
    Provider<BalanceCalculator>(
  (ref) {
    final expenses = ref.watch(expensesProvider);
    final payments = ref.watch(paymentsProvider);

    return BalanceCalculator(
      expenses: expenses,
      payments: payments,
    );
  },
);

// ================= CURRENT USER BALANCES =================

final currentUserBalancesProvider =
    Provider<Map<String, PersonalBalance>>(
  (ref) {
    final user = ref.watch(appUserProvider);

    final calculator =
        ref.watch(balanceCalculatorProvider);

    if (user == null) return {};

    return calculator.personalBalances(
      user.memberKey,
    );
  },
);

// ================= CURRENT USER DEBTS =================

final currentUserDebtsProvider =
    Provider<List<OutstandingDebt>>(
  (ref) {
    final user = ref.watch(appUserProvider);

    final calculator =
        ref.watch(balanceCalculatorProvider);

    if (user == null) return [];

    return calculator.debtsFor(
      user.memberKey,
    );
  },
);
