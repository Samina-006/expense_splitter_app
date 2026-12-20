import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_splitter_lab/data/providers.dart';
import 'package:expense_splitter_lab/presentation/screens/login_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/signup_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/home_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/group_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/create_group_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/add_expense_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/detail_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/balances_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/analytics_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/payment_approval_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/payment_history_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/payment_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/payment_settings_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/profile_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/receipt_screen.dart';
import 'package:expense_splitter_lab/presentation/screens/location_screen.dart';
import 'coverage_fixtures.dart';

Future<void> open(WidgetTester tester, Widget screen,
    {ProviderContainer? container}) async {
  final c = container ?? fixtureContainer();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(650, 2400);
  addTearDown(() {
    c.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(UncontrolledProviderScope(
    container: c, child: MaterialApp(home: screen)));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('Login rejects empty fields and allows password visibility', (t) async {
    await open(t, const LoginScreen(), container: fixtureContainer(user: null));
    await tap(t, find.widgetWithText(FilledButton, 'Login'));
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);
    await tap(t, find.byIcon(Icons.visibility_off));
    expect(t.widget<TextField>(find.byType(TextField).last).obscureText, isFalse);
  });

  testWidgets('Signup rejects invalid name and mismatched passwords', (t) async {
    await open(t, const SignupScreen(), container: fixtureContainer(user: null));
    await t.enterText(field('Password'), 'abcdef');
    await t.enterText(field('Confirm Password'), 'different');
    await tap(t, find.text('Create Account').last);
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('Group member form normalizes email and prevents duplicate selection', (t) async {
    await open(t, const CreateGroupScreen());
    await t.enterText(find.widgetWithText(TextField, 'Registered Email'), ' ALI@EXAMPLE.COM ');
    await tap(t, find.text('Add'));
    expect(find.text(ali), findsOneWidget);
    expect(find.text('2 members'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Registered Email'), ali);
    await tap(t, find.text('Add'));
    expect(find.text('This member is already selected'), findsOneWidget);
    expect(find.text('2 members'), findsOneWidget);
  });

  testWidgets('Group form refuses empty name', (t) async {
    await open(t, const CreateGroupScreen());
    await tap(t, find.widgetWithText(FilledButton, 'Create Group'));
    expect(find.text('Enter a group name'), findsOneWidget);
  });

  testWidgets('Home displays current account and group', (t) async {
    await open(t, const HomeScreen());
    expect(find.text('Expense Splitter'), findsOneWidget);
    expect(find.textContaining('Sara Test'), findsWidgets);
    expect(find.text('University Trip'), findsWidgets);
  });

  testWidgets('Empty home shows no groups', (t) async {
    await open(t, const HomeScreen(), container: fixtureContainer(groups: [], expenses: [], payments: []));
    expect(find.text('No groups yet'), findsOneWidget);
    expect(find.text('No expenses found'), findsOneWidget);
  });

  testWidgets('Group list displays shared group', (t) async {
    await open(t, const GroupScreen());
    expect(find.text('University Trip'), findsWidgets);
  });

  testWidgets('Group details show expense and hide it after search', (t) async {
    await open(t, const GroupScreen(id: 5));
    expect(find.text('Lunch expense'), findsWidgets);
    await t.enterText(find.byType(TextField).first, 'no-match-123');
    await t.pumpAndSettle();
    expect(find.text('No expenses found'), findsOneWidget);
  });

  testWidgets('Missing group and expense display useful error', (t) async {
    await open(t, const GroupScreen(id: 999));
    expect(find.text('Group not found'), findsOneWidget);
  });

  testWidgets('Expense details show partial settlement', (t) async {
    await open(t, const DetailScreen(id: 42));
    expect(find.text('Lunch expense'), findsWidgets);
    expect(find.text('Partially Settled'), findsWidgets);
  });

  testWidgets('Unknown expense displays error', (t) async {
    await open(t, const DetailScreen(id: 999));
    expect(find.text('Expense not found'), findsOneWidget);
  });

  testWidgets('Add expense changes between three split methods', (t) async {
    await open(t, const AddExpenseScreen(groupId: 5));
    expect(find.text('Divide the expense equally.'), findsOneWidget);
    await tap(t, chip('Custom'));
    expect(find.text('Enter an amount for each person.'), findsOneWidget);
    await tap(t, chip('Percentage'));
    expect(find.text('Assign a percentage to each person.'), findsOneWidget);
    await tap(t, chip('Equal'));
    expect(find.text('Divide the expense equally.'), findsOneWidget);
  });

  testWidgets('Editing restores existing expense name and amount', (t) async {
    await open(t, const AddExpenseScreen(editId: 42));
    expect(find.text('Edit Expense'), findsOneWidget);
    expect(find.text('Lunch expense'), findsOneWidget);
    expect(find.text('900.00'), findsWidgets);
  });

  testWidgets('Balances display the financial overview and filter selection', (t) async {
    await open(t, const BalancesScreen());
    expect(find.text('Your Financial Overview'), findsOneWidget);
    await tap(t, chip('You Owe'));
    expect(t.widget<ChoiceChip>(chip('You Owe')).selected, isTrue);
    await tap(t, chip('You Receive'));
    expect(t.widget<ChoiceChip>(chip('You Receive')).selected, isTrue);
  });

  testWidgets('Analytics displays totals and handles an empty filtered result', (t) async {
    await open(t, const AnalyticsScreen());
    expect(find.text('Expense Analytics'), findsOneWidget);
    await tap(t, chip('Settled'));
    expect(find.text('No Expenses Found'), findsOneWidget);
    await tap(t, find.byTooltip('Reset analytics filters'));
    expect(find.text('No Expenses Found'), findsNothing);
  });

  testWidgets('Approval search finds no payments for an unknown sender', (t) async {
    await open(t, const PaymentApprovalScreen());
    expect(find.text('Received Payments'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'no-match-123');
    await t.pumpAndSettle();
    expect(find.text('No matching payments'), findsOneWidget);
  });

  testWidgets('History search filters payment records', (t) async {
    await open(t, const PaymentHistoryScreen());
    expect(find.text('Payment History'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'no-match-123');
    await t.pumpAndSettle();
    expect(find.text('No matching payments'), findsOneWidget);
  });

  testWidgets('Payer cannot submit a payment to themselves', (t) async {
    await open(t, const PaymentScreen(expenseId: 42));
    expect(find.text('Payment Not Required'), findsOneWidget);
  });

  testWidgets('Member can select the full remaining amount', (t) async {
    await open(t, const PaymentScreen(expenseId: 42), container: fixtureContainer(user: member));
    expect(find.text('Settle Up'), findsOneWidget);
    await tap(t, find.text('Pay Full'));
    expect(find.text('200.00'), findsWidgets);
  });

  testWidgets('Payment account settings show configured accounts', (t) async {
    await open(t, const PaymentSettingsScreen());
    expect(find.text('Payment Settings'), findsOneWidget);
    expect(find.text('Payment Methods'), findsWidgets);
    expect(find.text('JazzCash'), findsWidgets);
  });

  testWidgets('Profile displays account name and changes theme preference', (t) async {
    final c = fixtureContainer();
    await open(t, const ProfileScreen(), container: c);
    expect(find.text('Sara Test'), findsWidgets);
    await tap(t, find.byType(SwitchListTile));
    expect(c.read(settingsProvider), isTrue);
  });

  testWidgets('Receipt manager displays no selected receipt', (t) async {
    await open(t, const ReceiptScreen(expenseId: 42));
   expect(find.text('Receipt Manager'), findsNWidgets(2));
    expect(find.text('No Receipt Selected'), findsOneWidget);
  });

  testWidgets('GPS screen offers location detection', (t) async {
    await open(t, const LocationScreen());
    expect(find.text('Find Your Location'), findsOneWidget);
    expect(find.text('Location Information'), findsOneWidget);
  });
}
