
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cloud_records.dart';

import 'payment.dart';
import 'expense.dart';
import 'providers.dart';

// ================= PAYMENT PROVIDER =================

final paymentsProvider =
    NotifierProvider<PaymentsNotifier, List<Payment>>(
  PaymentsNotifier.new,
);

// Only the sender and receiver subscribe to private payment proof fields.
final paymentProofProvider = StreamProvider.autoDispose.family<Map<String, dynamic>?, (int, int, int)>((ref, key) {
  final uid = ref.watch(appUserProvider.select((user) => user?.uid));
  if (uid == null) return Stream.value(null);
  return proofDocument(key.$1, key.$2, key.$3).snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites && !s.metadata.isFromCache)
      .map((s) => s.data());
});

class PaymentsNotifier extends Notifier<List<Payment>> {
  @override
  List<Payment> build() {
    final uid = ref.watch(appUserProvider.select((user) => user?.uid));
    final expenses = ref.watch(expensesProvider);
    if (uid == null) return [];
    final payments = <Payment>[];
    for (final expense in expenses) {
      for (final payment in expense.paymentRecords) {
        if (payment.senderUid == uid || payment.receiverUid == uid) {
          final data = ref.watch(paymentProofProvider((payment.groupId, payment.expenseId, payment.id))).asData?.value;
          payments.add(payment.copyWith(
            transactionReference: data?['reference'] as String? ?? '',
            note: data?['note'] as String? ?? '',
            rejectionReason: data?['rejectionReason'] as String? ?? '',
          ));
        } else {
          payments.add(payment);
        }
      }
    }
    return payments;
  }

  // ================= APPROVED AMOUNT =================

  int approvedAmount(
    int expenseId,
    String sender,
  ) {
    return state.where(
      (p) =>
          p.expenseId == expenseId &&
          p.sender == sender &&
          p.isApproved,
    ).fold<int>(
      0,
      (sum, p) => sum + p.cents,
    );
  }

  // ================= PENDING AMOUNT =================

  int pendingAmount(
    int expenseId,
    String sender,
  ) {
    return state.where(
      (p) =>
          p.expenseId == expenseId &&
          p.sender == sender &&
          p.isPending,
    ).fold<int>(
      0,
      (sum, p) => sum + p.cents,
    );
  }

  // ================= REMAINING DEBT =================

  int remainingAmount(
    Expense expense,
    String person,
  ) {
    if (expense.settled ||
        expense.payer == person) {
      return 0;
    }

    final share = expense.shareFor(person);

    final paid = approvedAmount(
      expense.id,
      person,
    );

    final remaining = share - paid;

    return remaining > 0 ? remaining : 0;
  }

  // Amount available for another payment
  int availableAmount(
    Expense expense,
    String person,
  ) {
    final remaining =
        remainingAmount(expense, person);

    final pending =
        pendingAmount(expense.id, person);

    if (pending > 0) return 0;
    final available = remaining;

    return available > 0 ? available : 0;
  }

  // ================= SUBMIT PAYMENT =================

  // Payment records and totals live on the same expense document, so
  // concurrent requests cannot overspend the same person's share.
  Future<String?> submitPayment({
    required int expenseId,
    required int cents,
    required PaymentMethod method,
    String transactionReference = '',
    String note = '',
  }) async {
    final user = ref.read(appUserProvider);
    if (user == null) return 'Please log in first';
    final expense = ref.read(expensesProvider).where((e) => e.id == expenseId).firstOrNull;
    if (expense == null) return 'Expense not found';
    final reference = method == PaymentMethod.cash ? '' : transactionReference.trim();
    if (method != PaymentMethod.cash && !RegExp(r'^[a-zA-Z0-9_-]{3,80}$').hasMatch(reference)) {
      return 'Use a transaction reference of 3–80 letters, digits, hyphens or underscores.';
    }
    if (note.trim().length > 500) return 'Use a note of at most 500 characters.';
    final id = cloudId();
    final key = '$id';
    final document = expenseDocument(expense.groupId, expense.id);
    final privateProof = proofDocument(expense.groupId, expense.id, id);
    final referenceKey = reference.isEmpty ? '' : '${user.uid}_${method.name}_${reference.toLowerCase()}';
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(document);
        if (!snapshot.exists) throw StateError('Expense not found.');
        final data = snapshot.data()!;
        final current = decodeExpense(data);
        final sender = user.memberKey;
        final groupSnapshot = await tx.get(cloudGroups.doc('${expense.groupId}'));
        final group = decodeGroup(groupSnapshot.data()!);
        if (current.settled || current.payerUid == user.uid ||
            current.participantIds[sender] != user.uid ||
            !group.memberIds.containsValue(user.uid) ||
            !group.memberIds.containsValue(current.payerUid)) {
          throw StateError('You cannot make a payment for this expense.');
        }
        if ((method == PaymentMethod.jazzCash || method == PaymentMethod.easyPaisa) && current.currency != 'PKR') {
          throw StateError('This wallet supports PKR only.');
        }
        final records = Map<String, dynamic>.from(data['paymentRecords'] as Map? ?? {});
        final totals = Map<String, dynamic>.from(data['paymentTotals'] as Map? ?? {});
        final previous = Map<String, dynamic>.from(totals[sender] as Map? ?? {'pending': 0, 'approved': 0});
        final approved = previous['approved'] as int;
        if ((previous['pending'] as int) != 0) throw StateError('Wait for your existing payment request to be reviewed.');
        if (cents <= 0 || cents > current.shareFor(sender) - approved) throw StateError('Payment exceeds your remaining debt.');
        if (records.length >= 200) throw StateError('This expense has reached its payment record limit.');
        if (records.containsKey(key)) throw StateError('Please try again.');
        final payment = Payment(
          id: id, expenseId: current.id, groupId: current.groupId,
          sender: sender, receiver: current.payer, senderUid: user.uid,
          receiverUid: current.payerUid, participantIndex: current.people.indexOf(sender),
          cents: cents, currency: current.currency, method: method, createdAt: DateTime.now(),
        );
        records[key] = encodePayment(payment);
        totals[sender] = {'pending': cents, 'approved': approved};
        tx.update(document, {'paymentRecords': records, 'paymentTotals': totals, 'lastPaymentId': key});
        tx.set(privateProof, {'senderUid': user.uid, 'receiverUid': current.payerUid,
          'reference': reference, 'referenceKey': referenceKey, 'note': note.trim(), 'rejectionReason': ''});
        if (referenceKey.isNotEmpty) {
          final claim = cloudGroups.doc('${expense.groupId}').collection('referenceClaims').doc(referenceKey);
          // Create-only security rule prevents reuse even across two expenses.
          tx.set(claim, {'expensePath': '${expense.id}', 'paymentId': key, 'senderUid': user.uid});
        }
      });
      return null;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Payment not saved: duplicate reference, changed membership or permission denied.'
          : 'Payment not saved (${e.code}). Please try again.';
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'Payment not saved. Please check your connection.';
    }
  }

  Future<String?> approvePayment(int paymentId) => _review(paymentId, true, '');

  Future<String?> rejectPayment(int paymentId, String reason) {
    if (reason.trim().isEmpty || reason.trim().length > 500) {
      return Future.value('Enter a rejection reason of 1–500 characters.');
    }
    return _review(paymentId, false, reason.trim());
  }

  Future<String?> _review(int paymentId, bool approve, String reason) async {
    final user = ref.read(appUserProvider);
    final payment = state.where((p) => p.id == paymentId).firstOrNull;
    if (user == null || payment == null) return 'Payment not found';
    if (payment.receiverUid != user.uid) return 'Only the recipient can review a payment.';
    final document = expenseDocument(payment.groupId, payment.expenseId);
    final key = '$paymentId';
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(document);
        if (!snapshot.exists) throw StateError('Expense not found.');
        final data = snapshot.data()!;
        final current = decodeExpense(data);
        final records = Map<String, dynamic>.from(data['paymentRecords'] as Map? ?? {});
        final raw = records[key];
        if (raw == null) throw StateError('Payment not found.');
        final saved = decodePayment(Map<String, dynamic>.from(raw as Map));
        if (!saved.isPending || saved.receiverUid != user.uid || current.settled) {
          throw StateError('This payment cannot be reviewed again.');
        }
        final totals = Map<String, dynamic>.from(data['paymentTotals'] as Map? ?? {});
        final previous = Map<String, dynamic>.from(totals[saved.sender] as Map);
        final approved = previous['approved'] as int;
        if ((previous['pending'] as int) != saved.cents) throw StateError('Payment state has changed.');
        if (approve && approved + saved.cents > current.shareFor(saved.sender)) {
          throw StateError('Approval would exceed the outstanding debt.');
        }
        records[key] = encodePayment(approve ? saved.approve() : saved.reject(reason));
        totals[saved.sender] = {'pending': 0, 'approved': approved + (approve ? saved.cents : 0)};
        tx.update(document, {'paymentRecords': records, 'paymentTotals': totals, 'lastPaymentId': key});
        if (!approve) {
          tx.update(proofDocument(payment.groupId, payment.expenseId, payment.id), {'rejectionReason': reason});
        }
      });
      return null;
    } on FirebaseException catch (e) {
      return 'Could not review payment (${e.code}).';
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not review payment. Please try again.';
    }
  }

  // ================= PAYMENT HISTORY =================

  List<Payment> paymentsForExpense(
    int expenseId,
  ) {
    return state.where(
      (p) => p.expenseId == expenseId,
    ).toList()
      ..sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );
  }

  // ================= FULL SETTLEMENT CHECK =================

  bool isFullyPaid(Expense expense) {
    for (final person in expense.people) {
      if (person == expense.payer) continue;

      if (remainingAmount(expense, person) > 0) {
        return false;
      }
    }

    return true;
  }
}

// ================= CURRENT USER PAYMENTS =================

final myPaymentsProvider = Provider<List<Payment>>(
  (ref) {
    final user = ref.watch(appUserProvider);
    final payments = ref.watch(paymentsProvider);

    if (user == null) return [];

    return payments.where(
      (p) =>
          p.sender == user.memberKey ||
          p.receiver == user.memberKey,
    ).toList()
      ..sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );
  },
);

// ================= SENT PAYMENTS =================

final sentPaymentsProvider = Provider<List<Payment>>(
  (ref) {
    final user = ref.watch(appUserProvider);
    final payments = ref.watch(paymentsProvider);

    if (user == null) return [];

    return payments.where(
      (p) => p.sender == user.memberKey,
    ).toList();
  },
);

// ================= RECEIVED PAYMENTS =================

final receivedPaymentsProvider = Provider<List<Payment>>(
  (ref) {
    final user = ref.watch(appUserProvider);
    final payments = ref.watch(paymentsProvider);

    if (user == null) return [];

    return payments.where(
      (p) => p.receiver == user.memberKey,
    ).toList();
  },
);

// ================= PENDING APPROVALS =================

final pendingApprovalsProvider =
    Provider<List<Payment>>(
  (ref) {
    final received =
        ref.watch(receivedPaymentsProvider);

    return received.where(
      (p) => p.isPending,
    ).toList();
  },
);

// ================= NOTIFICATION COUNT =================

final pendingPaymentCountProvider = Provider<int>(
  (ref) {
    return ref.watch(pendingApprovalsProvider).length;
  },
);
