import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_splitter_lab/data/balance_calculator.dart';
import 'package:expense_splitter_lab/data/payment.dart';
import 'package:expense_splitter_lab/data/payment_provider.dart';
import 'package:expense_splitter_lab/data/providers.dart';
import 'package:expense_splitter_lab/data/receipt_provider.dart';
import 'coverage_fixtures.dart';

void main() {
  test('Equal split distributes remainder without losing money', () {
    final expense = lunch.copyWith(cents: 10001);
    expect(expense.shares, {sara: 3334, ali: 3334, noor: 3333});
    expect(expense.shareFor('missing'), 0);
    expect(expense.formattedShare(noor), 'PKR 33.33');
    expect(expense.amount, 'PKR 100.01');
    expect(expense.isValidSplit, isTrue);
  });

  test('Custom and percentage shares must sum to expense', () {
    final expense = lunch.copyWith(splitType: 'Custom',
      customShares: {sara: 10000, ali: 30000, noor: 50000});
    expect(expense.isValidSplit, isTrue);
    expect(expense.shareFor(noor), 50000);
    expect(() => expense.shares[ali] = 0, throwsUnsupportedError);
    expect(expense.copyWith(splitType: 'Percentage').isValidSplit, isTrue);
    expect(expense.copyWith(customShares: {sara: 90000}).isValidSplit, isFalse);
    expect(expense.copyWith(customShares: {sara: -1, ali: 1, noor: 90000}).isValidSplit, isFalse);
    expect(expense.copyWith(cents: 1).isValidSplit, isFalse);
    expect(lunch.copyWith(people: []).isValidSplit, isFalse);
    expect(lunch.copyWith(cents: 0).isValidSplit, isFalse);
    expect(lunch.copyWith(people: []).shares, isEmpty);
  });

  test('Expense copy preserves data and can remove GPS', () {
    final located = lunch.copyWith(latitude: 33.7, longitude: 73.1,
      locationAccuracy: 10, locationCapturedAt: DateTime.utc(2026));
    expect(located.hasLocation, isTrue);
    expect(located.copyWith(title: 'Renamed').latitude, 33.7);
    final cleared = located.copyWith(clearLocation: true);
    expect(cleared.hasLocation, isFalse);
    expect(cleared.locationAccuracy, isNull);
    expect(cleared.locationCapturedAt, isNull);
    expect(located.hasLocation, isTrue);
    expect(lunch.toggle().toggle().settled, isFalse);
  });

  test('Payment methods and transitions preserve original payment', () {
    final labels = ['JazzCash', 'Easypaisa', 'Cash', 'Bank Transfer'];
    for (var i = 0; i < PaymentMethod.values.length; i++) {
      final original = payment(i, method: PaymentMethod.values[i]);
      expect(original.methodName, labels[i]);
      expect(original.amount, 'PKR 100.00');
      expect(original.statusName, 'Awaiting Approval');
      final approved = original.approve();
      expect(approved.statusName, 'Approved');
      expect(approved.reviewedAt, isNotNull);
      expect(approved.reject('late'), same(approved));
      final rejected = original.reject('  wrong account  ');
      expect(rejected.statusName, 'Rejected');
      expect(rejected.rejectionReason, 'wrong account');
      expect(rejected.approve(), same(rejected));
      expect(original.isPending, isTrue);
      expect(original.copyWith(note: 'test').note, 'test');
    }
  });

  test('Balances ignore unrelated ledger entries and clamp overpayments', () {
    final calc = BalanceCalculator(expenses: [lunch, taxi], payments: [
      ...samplePayments,
      payment(5, groupId: 999, status: PaymentStatus.approved),
      payment(6, currency: 'USD', status: PaymentStatus.approved),
      payment(7, receiver: noor, status: PaymentStatus.approved),
    ]);
    expect(calc.approvedAmount(lunch, ali), 10000);
    expect(calc.pendingAmount(lunch, noor), 10000);
    expect(calc.remainingShare(lunch, sara), 0);
    expect(calc.availableToPay(lunch, noor), 0);
    expect(calc.availableToPay(lunch, ali), 20000);
    expect(calc.originalDebt(lunch), 60000);
    expect(calc.outstandingAmount(lunch), 50000);
    expect(calc.totalApproved(lunch), 10000);
    expect(calc.totalPending(lunch), 10000);
    expect(calc.paymentProgress(lunch), closeTo(1 / 6, 1e-10));
    expect(calc.isFullySettled(lunch), isFalse);
    expect(calc.personalBalances(sara)['PKR']!.net, 20000);
    expect(calc.netBalances()['PKR'], {sara: 20000, ali: 10000, noor: -30000});
    expect(calc.debtsFor(sara).length, 3);
    expect(calc.debtsFor(sara, groupId: 999), isEmpty);
    expect(calc.debtsFor(sara).first.amount, 'PKR 200.00');
    expect(calc.remainingShare(lunch.toggle(), ali), 0);
    final overpaid = BalanceCalculator(expenses: [lunch], payments: [
      payment(8, cents: 40000, status: PaymentStatus.approved),
      payment(9, sender: noor, cents: 30000, status: PaymentStatus.approved),
    ]);
    expect(overpaid.totalApproved(lunch), 60000);
    expect(overpaid.isFullySettled(lunch), isTrue);
    expect(overpaid.paymentProgress(lunch), 1);
    expect(overpaid.debtsFor(sara), isEmpty);
  });

  test('Payment providers return current user records and update counts', () {
    final c = fixtureContainer();
    addTearDown(c.dispose);
    expect(c.read(myPaymentsProvider).map((p) => p.id), [4, 3, 2, 1]);
    expect(c.read(sentPaymentsProvider).single.id, 4);
    expect(c.read(receivedPaymentsProvider).length, 3);
    expect(c.read(pendingApprovalsProvider).single.id, 2);
    expect(c.read(pendingPaymentCountProvider), 1);
    expect(c.read(currentUserBalancesProvider)['PKR']!.net, 20000);
    expect(c.read(currentUserDebtsProvider).length, 3);
    final notifier = c.read(paymentsProvider.notifier) as TestPayments;
    expect(notifier.approvedAmount(42, ali), 10000);
    expect(notifier.pendingAmount(42, noor), 10000);
    expect(notifier.remainingAmount(lunch, ali), 20000);
    expect(notifier.availableAmount(lunch, noor), 0);
    notifier.replace(samplePayments.map((p) => p.id == 2 ? p.approve() : p).toList());
    expect(c.read(pendingPaymentCountProvider), 0);
    expect(c.read(currentUserBalancesProvider)['PKR']!.net, 10000);
  });

  test('Payment account validation, masking and user identity', () {
    expect(accounts.configuredMethods, 3);
    expect(accounts.hasAnyPaymentMethod, isTrue);
    expect(accounts.maskedJazzCash, '••••••4567');
    expect(accounts.maskedBankAccount, '••••••7890');
    expect(accounts.maskedIban, 'Not configured');
    expect(accounts.maskedEasyPaisa, '••••••4567');
    expect(PaymentDetails.maskNumber('12'), '••');
    expect(const PaymentDetails().configuredMethods, 0);
    expect(const PaymentDetails(bankName: 'Bank').hasBankTransfer, isFalse);
    expect(PaymentDetails.fromFirestore({'bankName': 123}).bankName, '');
    expect(PaymentDetails.fromFirestore(null).hasAnyPaymentMethod, isFalse);
    expect(accounts.copyWith(bankAccountNumber: '', bankIban: 'PK123').hasBankTransfer, isTrue);
    expect(owner.copyWith(email: ' SARA@EXAMPLE.COM ').memberKey, sara);
    expect(owner.copyWith(name: 'Changed').uid, owner.uid);
  });

  test('Settings and receipt state change without writing to Firebase', () {
    final c = fixtureContainer();
    addTearDown(c.dispose);
    expect(c.read(settingsProvider), isFalse);
    c.read(settingsProvider.notifier).setDark(true);
    expect(c.read(settingsProvider), isTrue);
    final notifier = c.read(receiptsProvider.notifier);
    final bytes = Uint8List(1024);
    notifier.attachReceipt(expenseId: 42, fileName: 'test.jpg', bytes: bytes, uploadedBy: sara);
    bytes[0] = 99;
    final receipt = c.read(expenseReceiptProvider(42))!;
    expect(receipt.fileName, 'test.jpg');
    expect(receipt.sizeInKB, 1);
    expect(receipt.bytes.first, 0);
    expect(notifier.getReceipt(42), same(receipt));
    notifier.removeReceipt(42);
    expect(c.read(expenseReceiptProvider(42)), isNull);
    notifier.attachReceipt(expenseId: 42, fileName: 'new.jpg', bytes: bytes, uploadedBy: sara);
    (c.read(appUserProvider.notifier) as TestUser).change(member);
    expect(c.read(receiptsProvider), isEmpty);
  });

  test('Expense provider enforces admin and valid split constraints', () {
    final c = fixtureContainer();
    addTearDown(c.dispose);
    final notifier = c.read(expensesProvider.notifier);
    expect(notifier.isAdmin(5), isTrue);
    expect(notifier.canModifyExpense(42), isTrue);
    expect(notifier.canModifyExpense(999), isFalse);
    expect(notifier.validExpense(lunch), isTrue);
    expect(notifier.validExpense(lunch.copyWith(title: ' ')), isFalse);
    expect(notifier.validExpense(lunch.copyWith(splitType: 'Invalid')), isFalse);
    expect(notifier.validExpense(lunch.copyWith(people: [sara, sara])), isFalse);
    expect(() => notifier.ensureEditable(999), throwsStateError);
    (c.read(appUserProvider.notifier) as TestUser).change(member);
    expect(notifier.isAdmin(5), isFalse);
    expect(() => notifier.ensureEditable(42), throwsStateError);
  });

  test('Legacy balances exclude manually settled expenses', () {
    expect(balancesFor([lunch, taxi.toggle()])['PKR'],
      {sara: 60000, ali: -30000, noor: -30000});
    expect(personalBalancesFor([lunch, taxi], sara)['PKR']!.net, 30000);
    expect(balancesFor([lunch.copyWith(people: [])]), isEmpty);
  });
}
