import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_splitter_lab/data/expense.dart';
import 'package:expense_splitter_lab/data/payment.dart';
import 'package:expense_splitter_lab/data/providers.dart';
import 'package:expense_splitter_lab/data/payment_provider.dart';

const sara = 'sara@example.com';
const ali = 'ali@example.com';
const noor = 'noor@example.com';
const accounts = PaymentDetails(jazzCashNumber: '03001234567',
  jazzCashAccountTitle: 'Sara Test', easyPaisaNumber: '03111234567',
  easyPaisaAccountTitle: 'Sara Test', bankName: 'Test Bank',
  bankAccountTitle: 'Sara Test', bankAccountNumber: '1234567890');
const owner = AppUser(uid: 'sara-id', name: 'Sara Test', email: sara,
  paymentDetails: accounts);
const member = AppUser(uid: 'ali-id', name: 'Ali Test', email: ali);
final trip = ExpenseGroup(5, 'University Trip', [sara, ali, noor],
  createdBy: sara, adminUid: owner.uid,
  memberIds: {sara: owner.uid, ali: member.uid, noor: 'noor-id'},
  description: 'Travel with classmates');
final lunch = Expense(42, 5, 'Lunch expense', 90000, 'PKR', sara,
  [sara, ali, noor], createdAt: DateTime(2026, 12, 15),
  payerUid: owner.uid, participantIds: trip.memberIds);
final taxi = Expense(43, 5, 'Taxi fare', 60000, 'PKR', ali, [sara, ali],
  createdAt: DateTime(2026, 12, 16),
  payerUid: member.uid, participantIds: trip.memberIds);
Payment payment(int id, {int cents = 10000, int expenseId = 42,
    int groupId = 5, String sender = ali, String receiver = sara,
    String currency = 'PKR', PaymentMethod method = PaymentMethod.cash,
    PaymentStatus status = PaymentStatus.pending}) => Payment(
  id: id, expenseId: expenseId, groupId: groupId, sender: sender,
  receiver: receiver, cents: cents, currency: currency, method: method,
  status: status, createdAt: DateTime(2026, 12, 16).add(Duration(minutes: id)));
final samplePayments = [
  payment(1, status: PaymentStatus.approved, method: PaymentMethod.jazzCash),
  payment(2, sender: noor, method: PaymentMethod.easyPaisa),
  payment(3, status: PaymentStatus.rejected, method: PaymentMethod.bankTransfer),
  payment(4, expenseId: 43, sender: sara, receiver: ali),
];

class TestUser extends AppUserNotifier {
  TestUser(this.initial);
  final AppUser? initial;
  @override
  AppUser? build() => initial;
  void change(AppUser? value) => state = value;
}

class TestGroups extends GroupsNotifier {
  TestGroups(this.initial);
  final List<ExpenseGroup> initial;
  @override
  List<ExpenseGroup> build() => initial;
}

class TestExpenses extends ExpensesNotifier {
  TestExpenses(this.initial);
  final List<Expense> initial;
  @override
  List<Expense> build() => initial;
}

class TestPayments extends PaymentsNotifier {
  TestPayments(this.initial);
  final List<Payment> initial;
  @override
  List<Payment> build() => initial;
  void replace(List<Payment> value) => state = value;
}

ProviderContainer fixtureContainer({
  AppUser? user = owner,
  List<ExpenseGroup>? groups,
  List<Expense>? expenses,
  List<Payment>? payments,
}) => ProviderContainer(overrides: [
  appUserProvider.overrideWith(() => TestUser(user)),
  groupsProvider.overrideWith(() => TestGroups(groups ?? [trip])),
  expensesProvider.overrideWith(() => TestExpenses(expenses ?? [lunch, taxi])),
  paymentsProvider.overrideWith(() => TestPayments(payments ?? samplePayments)),
  cloudRecordsStatusProvider.overrideWithValue(null),
  recipientPaymentDetailsProvider(42).overrideWithValue(accounts),
]);
