import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_splitter_lab/data/providers.dart';
import 'package:expense_splitter_lab/main.dart';
import 'package:expense_splitter_lab/data/expense.dart';
import 'package:expense_splitter_lab/data/payment.dart';
import 'package:expense_splitter_lab/data/balance_calculator.dart';
import 'package:expense_splitter_lab/data/cloud_records.dart';
import 'package:expense_splitter_lab/app/router.dart';

void main() {
  test('Phase 2 expenses load without an existing payment ledger', () {
    final expense = Expense(42, 5, 'Lunch', 1000000, 'PKR', 'sara@example.com',
      ['sara@example.com', 'ali@example.com'], payerUid: 'uid-sara',
      createdAt: DateTime.utc(2026, 12, 19), participantIds: {'sara@example.com': 'uid-sara', 'ali@example.com': 'uid-ali'});
    final data = encodeExpense(expense);
    expect(decodeExpense(data).paymentRecords, isEmpty);
    final payment = Payment(id: 1, expenseId: 42, groupId: 5,
      sender: 'ali@example.com', receiver: 'sara@example.com',
      senderUid: 'uid-ali', receiverUid: 'uid-sara', participantIndex: 1,
      cents: 100000, currency: 'PKR', method: PaymentMethod.cash,
      createdAt: DateTime.utc(2026, 12, 19), note: 'Private note');
    final encoded = encodePayment(payment);
    expect(encoded.containsKey('note'), isFalse);
    expect(encoded.containsKey('transactionReference'), isFalse);
    data['paymentRecords'] = {'1': encoded};
    final restored = decodeExpense(data);
    final pending = restored.paymentRecords.single;
    expect(pending.senderUid, 'uid-ali');
    expect(pending.isPending, isTrue);
    final pendingCalc = BalanceCalculator(expenses: [restored], payments: [pending]);
    expect(pendingCalc.remainingShare(restored, pending.sender), 500000);
    expect(pendingCalc.availableToPay(restored, pending.sender), 0);
    final approved = decodePayment(encodePayment(pending.approve()));
    final approvedCalc = BalanceCalculator(expenses: [restored], payments: [approved]);
    expect(approved.isApproved, isTrue);
    expect(approvedCalc.remainingShare(restored, pending.sender), 400000);
    expect(approvedCalc.availableToPay(restored, pending.sender), 400000);
    final rejected = pending.reject('Not received');
    final rejectedCalc = BalanceCalculator(expenses: [restored], payments: [rejected]);
    expect(rejectedCalc.remainingShare(restored, pending.sender), 500000);
    expect(rejectedCalc.availableToPay(restored, pending.sender), 500000);
  });

  test('Expense serialization keeps UID identity, splits and GPS', () {
    final expense = Expense(42, 5, 'Tea', 10001, 'PKR', 'sara@example.com',
      ['sara@example.com', 'ali@example.com'],
      payerUid: 'uid-sara', participantIds: {
        'sara@example.com': 'uid-sara', 'ali@example.com': 'uid-ali',
      }, createdAt: DateTime.utc(2026, 12, 19), latitude: 33.7, longitude: 73.1);
    final added = decodeExpense(encodeExpense(expense));
    expect(added.payerUid, 'uid-sara');
    expect(added.participantIds['ali@example.com'], 'uid-ali');
    expect(added.latitude, 33.7);
    expect(added.isValidSplit, isTrue);
    final balances = balancesFor([added])['PKR']!;
    expect(balances['sara@example.com'], 5000);
    expect(balances['ali@example.com'], -5000);
    expect(added.toggle().settled, isTrue);
    expect(added.toggle().payerUid, 'uid-sara');
  });

  test('Group serialization preserves admin and member UIDs', () {
    final group = ExpenseGroup(5, 'Trip', ['sara@example.com', 'ali@example.com'],
      createdBy: 'sara@example.com', adminUid: 'uid-sara',
      memberIds: {'sara@example.com': 'uid-sara', 'ali@example.com': 'uid-ali'});
    final restored = decodeGroup(encodeGroup(group));
    expect(restored.adminUid, 'uid-sara');
    expect(restored.copyWith(name: 'Renamed').memberIds['ali@example.com'], 'uid-ali');
  });

  test('Payment details round trip without storing passwords', () {
    const details = PaymentDetails(
      jazzCashNumber: '03001234567',
      jazzCashAccountTitle: 'Test Account',
    );
    final decoded = PaymentDetails.fromFirestore(details.toFirestore());
    expect(decoded.jazzCashNumber, details.jazzCashNumber);
    expect(decoded.jazzCashAccountTitle, details.jazzCashAccountTitle);
    expect(decoded.bankName, '');
    expect(details.toFirestore().containsKey('password'), false);
  });

  test('New sessions start without dummy records', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(groupsProvider), isEmpty);
    expect(container.read(expensesProvider), isEmpty);
    expect(container.read(appUserProvider), isNull);
  });

  testWidgets('Signed-out users cannot open private routes', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ));
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);
    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);
    router.go('/detail/2');
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
