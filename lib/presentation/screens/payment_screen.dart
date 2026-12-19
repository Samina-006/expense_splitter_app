
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/providers.dart';
import '../../data/biometric_service.dart';
import '../../data/expense.dart';
import '../../data/payment.dart';
import '../../data/payment_provider.dart';
import '../../data/balance_calculator.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final int expenseId;

  const PaymentScreen({
    super.key,
    required this.expenseId,
  });

  @override
  ConsumerState<PaymentScreen> createState() =>
      _PaymentScreenState();
}

class _PaymentScreenState
    extends ConsumerState<PaymentScreen> {
  final formKey = GlobalKey<FormState>();

  final amountController = TextEditingController();
  final referenceController = TextEditingController();
  final noteController = TextEditingController();

  PaymentMethod selectedMethod = PaymentMethod.cash;

  bool submitting = false;
  bool launching = false;

  // ================= INITIALIZATION =================

  @override
  void initState() {
    super.initState();

    final user = ref.read(appUserProvider);

    final expense = ref.read(expensesProvider)
        .where((e) => e.id == widget.expenseId)
        .firstOrNull;

    if (user != null && expense != null) {
      final calculator = ref.read(
        balanceCalculatorProvider,
      );

      final available = calculator.availableToPay(
        expense,
        user.memberKey,
      );

      if (available > 0) {
        amountController.text = money(available);
      }
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    referenceController.dispose();
    noteController.dispose();

    super.dispose();
  }

  // ================= HELPERS =================

  String money(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  int? parseAmount(String input) {
    final value = input.trim();

    if (!RegExp(
      r'^\d+(\.\d{1,2})?$',
    ).hasMatch(value)) {
      return null;
    }

    final number = double.tryParse(value);

    if (number == null ||
        !number.isFinite ||
        number <= 0 ||
        number > 1000000000) {
      return null;
    }

    return (number * 100).round();
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  String methodName(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.jazzCash:
        return 'JazzCash';

      case PaymentMethod.easyPaisa:
        return 'Easypaisa';

      case PaymentMethod.cash:
        return 'Cash';

      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
    }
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

  Color methodColor(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.jazzCash:
        return const Color(0xFFC62828);

      case PaymentMethod.easyPaisa:
        return const Color(0xFF168B48);

      case PaymentMethod.cash:
        return const Color(0xFF168B48);

      case PaymentMethod.bankTransfer:
        return const Color(0xFF245B91);
    }
  }

  String methodDescription(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.jazzCash:
        return 'External JazzCash mobile wallet';

      case PaymentMethod.easyPaisa:
        return 'External Easypaisa mobile wallet';

      case PaymentMethod.cash:
        return 'Record a cash payment';

      case PaymentMethod.bankTransfer:
        return 'Record an external bank transfer';
    }
  }

  bool isLocalWallet(PaymentMethod method) {
    return method == PaymentMethod.jazzCash ||
        method == PaymentMethod.easyPaisa;
  }

  bool supportsCurrency(
    PaymentMethod method,
    String currency,
  ) {
    if (isLocalWallet(method)) {
      return currency == 'PKR';
    }

    return true;
  }

  // ================= ACCOUNT AVAILABILITY =================

  bool hasReceivingAccount(
    PaymentMethod method,
    PaymentDetails? details,
  ) {
    switch (method) {
      case PaymentMethod.jazzCash:
        return details?.hasJazzCash ?? false;

      case PaymentMethod.easyPaisa:
        return details?.hasEasyPaisa ?? false;

      case PaymentMethod.bankTransfer:
        return details?.hasBankTransfer ?? false;

      case PaymentMethod.cash:
        return true;
    }
  }

  // ================= COPY INFORMATION =================

  Future<void> copyText(
    String text,
    String label,
  ) async {
    if (text.trim().isEmpty) return;

    try {
      await Clipboard.setData(
        ClipboardData(text: text),
      );

      if (!mounted) return;

      message('$label copied successfully');

    } catch (_) {
      if (!mounted) return;

      message('Unable to copy $label');
    }
  }

  void selectAmount(int cents) {
    setState(() {
      amountController.text = money(cents);
    });
  }

  // ================= EXTERNAL WALLET LINKS =================

  Future<void> openExternalWallet(
    PaymentMethod method,
  ) async {
    if (launching || submitting) return;

    String website;

    if (method == PaymentMethod.jazzCash) {
      website = 'https://www.jazzcash.com.pk/';
    } else if (method == PaymentMethod.easyPaisa) {
      website = 'https://easypaisa.com.pk/';
    } else {
      return;
    }

    setState(() {
      launching = true;
    });

    try {
      final uri = Uri.parse(website);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

      if (!mounted) return;

      if (!opened) {
        message(
          'Unable to open the wallet website. '
          'Please open your wallet manually.',
        );
      }

    } catch (_) {
      if (!mounted) return;

      message(
        'Unable to open the website. '
        'Please open your wallet manually.',
      );

    } finally {
      if (mounted) {
        setState(() {
          launching = false;
        });
      }
    }
  }

  // ================= OPEN WALLET APP LISTING =================

  Future<void> openWalletAppListing(
    PaymentMethod method,
    bool ios,
  ) async {
    String link;

    if (method == PaymentMethod.jazzCash) {
      link = ios
          ? 'https://apps.apple.com/pk/app/'
            'jazzcash-your-mobile-account/id1224617688'
          : 'https://play.google.com/store/apps/details'
            '?id=com.techlogix.mobilinkcustomer';

    } else if (method == PaymentMethod.easyPaisa) {
      link = ios
          ? 'https://apps.apple.com/pk/app/'
            'easypaisa-a-digital-bank/id1227725092'
          : 'https://play.google.com/store/apps/details'
            '?id=pk.com.telenor.phoenix';

    } else {
      return;
    }

    try {
      final opened = await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

      if (!mounted) return;

      if (!opened) {
        message('Unable to open the app listing');
      }

    } catch (_) {
      if (!mounted) return;

      message('Unable to open the app listing');
    }
  }

  // ================= SUBMIT PAYMENT =================

  Future<void> submitPayment() async {
    if (submitting) return;

    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    final user = ref.read(appUserProvider);

    final expense = ref.read(expensesProvider)
        .where((e) => e.id == widget.expenseId)
        .firstOrNull;

    if (user == null || expense == null) {
      message('User or expense not found');
      return;
    }

    final cents = parseAmount(
      amountController.text,
    );

    if (cents == null) {
      message('Enter a valid payment amount');
      return;
    }

    final calculator = ref.read(
      balanceCalculatorProvider,
    );

    final available = calculator.availableToPay(
      expense,
      user.memberKey,
    );

    if (cents > available) {
      message('Payment exceeds the available debt');
      return;
    }

    final method = selectedMethod;

    if (!supportsCurrency(
      method,
      expense.currency,
    )) {
      message('Payment method does not support this currency');
      return;
    }

    final reference = method == PaymentMethod.cash
        ? ''
        : referenceController.text.trim();

    final note = noteController.text.trim();

    FocusScope.of(context).unfocus();

    setState(() {
      submitting = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'Confirm Payment Record',
          ),

          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'Recipient: ${expense.payer}',
                ),

                const SizedBox(height: 8),

                Text(
                  'Amount: ${expense.currency} '
                  '${money(cents)}',
                ),

                const SizedBox(height: 8),

                Text(
                  'Method: ${methodName(method)}',
                ),

                if (reference.isNotEmpty) ...[
                  const SizedBox(height: 8),

                  Text(
                    'Reference: $reference',
                  ),
                ],

                const SizedBox(height: 16),

                const Text(
                  'Confirm that you have already made '
                  'this payment externally. This app '
                  'only records it for recipient approval.',
                ),

                const SizedBox(height: 12),

                const Text(
                  'For this development version, '
                  'use simulated payments only.',
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(
                    dialogContext,
                    false,
                  ),

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () =>
                  Navigator.pop(
                    dialogContext,
                    true,
                  ),

              child: const Text('Submit'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final biometricAllowed = await BiometricService().authenticateIfEnabled(
        user.email,
        reason: 'Verify your identity before submitting this payment',
      );
      if (!mounted) return;
      if (!biometricAllowed) {
        message('Biometric verification is required to submit this payment.');
        return;
      }

      final currentUser =
          ref.read(appUserProvider);

      if (currentUser == null ||
          currentUser.email != user.email) {
        message('Your login has changed');
        return;
      }

      final currentExpense =
          ref.read(expensesProvider)
              .where(
                (e) => e.id == widget.expenseId,
              )
              .firstOrNull;

      if (currentExpense == null ||
          currentExpense.payer != expense.payer ||
          currentExpense.currency != expense.currency ||
          currentExpense.groupId != expense.groupId) {
        message(
          'Expense information has changed. '
          'Please review the payment again.',
        );

        return;
      }

      final error = await ref.read(
        paymentsProvider.notifier,
      ).submitPayment(
        expenseId: widget.expenseId,

        cents: cents,

        method: method,

        transactionReference: reference,

        note: note,
      );

      if (!mounted) return;
      if (error != null) {
        message(error);
        return;
      }

      if (!mounted) return;

      await showSuccessDialog(
        expense,
        cents,
      );

      if (!mounted) return;

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/detail/${expense.id}');
      }

    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  // ================= SUCCESS DIALOG =================

  Future<void> showSuccessDialog(
    Expense expense,
    int cents,
  ) async {
    await showDialog<void>(
      context: context,

      barrierDismissible: false,

      builder: (dialogContext) => AlertDialog(
        title: const Column(
          children: [
            Icon(
              Icons.check_circle_outline,

              size: 64,

              color: Color(0xFF16A34A),
            ),

            SizedBox(height: 12),

            Text(
              'Payment Submitted',

              textAlign: TextAlign.center,
            ),
          ],
        ),

        content: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Text(
              '${expense.currency} ${money(cents)}',

              style: const TextStyle(
                fontSize: 28,

                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Recipient: ${expense.payer}',
            ),

            const SizedBox(height: 12),

            const Chip(
              avatar: Icon(
                Icons.schedule,

                size: 18,
              ),

              label: Text(
                'Awaiting Approval',
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Your payment record has been submitted. '
              'Your debt will decrease when the '
              'recipient approves it.',

              textAlign: TextAlign.center,
            ),
          ],
        ),

        actions: [
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext),

            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  // ================= FINANCIAL SUMMARY ROW =================

  Widget financialRow(
    String label,
    String value, {
    Color color = Colors.white,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(
              label,

              style: const TextStyle(
                color: Colors.white70,
              ),
            ),
          ),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: TextStyle(
                color: color,

                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= PAYMENT SUMMARY =================

  Widget paymentSummary(
    Expense expense,
    String userName,
    BalanceCalculator calculator,
  ) {
    final share =
        expense.shareFor(userName);

    final approved =
        calculator.approvedAmount(
      expense,
      userName,
    );

    final pending =
        calculator.pendingAmount(
      expense,
      userName,
    );

    final remaining =
        calculator.remainingShare(
      expense,
      userName,
    );

    final available =
        calculator.availableToPay(
      expense,
      userName,
    );

    return Container(
      width: double.infinity,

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
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'Paying To',

            style: TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white24,

                child: Text(
                  expense.payer.isEmpty
                      ? '?'
                      : expense.payer[0]
                          .toUpperCase(),

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  expense.payer,

                  style: const TextStyle(
                    color: Colors.white,

                    fontSize: 23,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Divider(
            color: Colors.white30,
          ),

          financialRow(
            'Original share',

            '${expense.currency} ${money(share)}',
          ),

          financialRow(
            'Approved payments',

            '${expense.currency} ${money(approved)}',

            color: const Color(0xFF86EFAC),
          ),

          financialRow(
            'Awaiting approval',

            '${expense.currency} ${money(pending)}',

            color: const Color(0xFFFFD580),
          ),

          financialRow(
            'Remaining debt',

            '${expense.currency} ${money(remaining)}',

            color: const Color(0xFFFFB4AB),
          ),

          const Divider(
            color: Colors.white30,
          ),

          const SizedBox(height: 8),

          const Text(
            'Available to Pay',

            style: TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${expense.currency} ${money(available)}',

            style: const TextStyle(
              color: Colors.white,

              fontSize: 28,

              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ================= PAYMENT METHOD CARD =================

  Widget paymentMethodCard(
    PaymentMethod method,
    String currency,
    PaymentDetails? details,
  ) {
    final colors =
        Theme.of(context).colorScheme;

    final selected =
        selectedMethod == method;

    final enabled =
        !submitting &&
        supportsCurrency(method, currency);

    final configured =
        hasReceivingAccount(method, details);

    final brandColor =
        methodColor(method);

    return Card(
      color: selected
          ? colors.primaryContainer
          : null,

      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(16),

        side: BorderSide(
          color: selected
              ? colors.primary
              : Colors.transparent,

          width: 1.5,
        ),
      ),

      child: ListTile(
        enabled: enabled,

        leading: CircleAvatar(
          backgroundColor:
              brandColor.withValues(
                alpha: 0.12,
              ),

          child: Icon(
            methodIcon(method),

            color: brandColor,
          ),
        ),

        title: Text(
          methodName(method),

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Text(
              !supportsCurrency(method, currency)
                  ? 'Available for PKR only'
                  : methodDescription(method),
            ),

            if (method != PaymentMethod.cash &&
                supportsCurrency(method, currency))
              Text(
                configured
                    ? 'Recipient details available'
                    : 'Recipient details not configured '
                      'or unavailable',

                style: TextStyle(
                  fontSize: 11,

                  color: configured
                      ? const Color(0xFF16A34A)
                      : colors.outline,
                ),
              ),
          ],
        ),

        trailing: Icon(
          selected
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,

          color: selected
              ? colors.primary
              : colors.outline,
        ),

        onTap: !enabled
            ? null
            : () {
                setState(() {
                  if (selectedMethod != method) {
                    referenceController.clear();
                  }

                  selectedMethod = method;
                });
              },
      ),
    );
  }

  // ================= ACCOUNT INFORMATION ROW =================

  Widget accountInformation(
    String label,
    String value, {
    bool copyable = false,
  }) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  label,

                  style: Theme.of(context)
                      .textTheme.bodySmall,
                ),

                const SizedBox(height: 4),

                SelectableText(
                  value,

                  style: const TextStyle(
                    fontSize: 16,

                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          if (copyable)
            IconButton(
              tooltip: 'Copy $label',

              icon: const Icon(
                Icons.copy_outlined,
              ),

              onPressed: submitting
                  ? null
                  : () => copyText(
                        value,
                        label,
                      ),
            ),
        ],
      ),
    );
  }

  // ================= COPY PAYMENT AMOUNT =================

  Widget copyAmountButton(
    Expense expense,
    int available,
  ) {
    final amount = parseAmount(
      amountController.text,
    );

    final valid =
        amount != null &&
        amount <= available;

    return SizedBox(
      width: double.infinity,

      child: OutlinedButton.icon(
        onPressed:
            submitting || !valid
                ? null
                : () => copyText(
                      money(amount!),
                      'Payment amount',
                    ),

        icon: const Icon(
          Icons.copy_outlined,
        ),

        label: Text(
          valid
              ? 'Copy Amount: ${expense.currency} '
                '${money(amount!)}'
              : 'Enter a valid amount first',
        ),
      ),
    );
  }

  // ================= RECIPIENT ACCOUNT CARD =================

  Widget recipientAccountCard(
    Expense expense,
    PaymentDetails? details,
    int available,
  ) {
    final colors =
        Theme.of(context).colorScheme;

    final configured =
        hasReceivingAccount(
      selectedMethod,
      details,
    );

    // Cash does not require account details.

    if (selectedMethod == PaymentMethod.cash) {
      return AppCard(
        title: 'Cash Payment',

        subtitle:
            'Record cash paid to ${expense.payer}. '
            'During development, simulate this payment only.',

        icon: Icons.payments_outlined,
      );
    }

    return Card(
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
                      methodColor(selectedMethod)
                          .withValues(alpha: 0.12),

                  child: Icon(
                    methodIcon(selectedMethod),

                    color:
                        methodColor(selectedMethod),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        methodName(selectedMethod),

                        style: const TextStyle(
                          fontSize: 18,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        'Recipient: ${expense.payer}',
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Divider(),

            // ================= NO ACCOUNT DETAILS =================

            if (!configured || details == null) ...[
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color:
                      colors.tertiaryContainer,

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Account Details Unavailable',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,

                        color:
                            colors.onTertiaryContainer,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '${expense.payer} has not '
                      'configured this payment method '
                      'or the account cannot be uniquely '
                      'identified.\n\n'
                      'Ask the recipient to configure '
                      'their receiving account in Profile '
                      '→ Payment Settings.',

                      style: TextStyle(
                        color:
                            colors.onTertiaryContainer,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Ask the payer to share receiving details from the expense screen. You may still record a simulated '
                'external payment using a test reference.',

                style: TextStyle(fontSize: 12),
              ),

            ] else ...[

              // ================= JAZZCASH ACCOUNT =================

              if (selectedMethod ==
                  PaymentMethod.jazzCash) ...[
                accountInformation(
                  'Account Title',

                  details.jazzCashAccountTitle,
                ),

                accountInformation(
                  'JazzCash Number',

                  details.jazzCashNumber,

                  copyable: true,
                ),
              ],

              // ================= EASYPAISA ACCOUNT =================

              if (selectedMethod ==
                  PaymentMethod.easyPaisa) ...[
                accountInformation(
                  'Account Title',

                  details.easyPaisaAccountTitle,
                ),

                accountInformation(
                  'Easypaisa Number',

                  details.easyPaisaNumber,

                  copyable: true,
                ),
              ],

              // ================= BANK ACCOUNT =================

              if (selectedMethod ==
                  PaymentMethod.bankTransfer) ...[
                accountInformation(
                  'Bank Name',

                  details.bankName,
                ),

                accountInformation(
                  'Account Title',

                  details.bankAccountTitle,
                ),

                accountInformation(
                  'Account Number',

                  details.bankAccountNumber,

                  copyable: true,
                ),

                accountInformation(
                  'IBAN',

                  details.bankIban,

                  copyable: true,
                ),

                if (expense.currency != 'PKR')
                  const Padding(
                    padding: EdgeInsets.only(
                      top: 8,
                    ),

                    child: Text(
                      'Confirm that the receiving account '
                      'supports the expense currency.',
                    ),
                  ),
              ],

              const SizedBox(height: 12),

              const Text(
                'These are user-provided receiving account '
                'details, not verified financial accounts. '
                'Do not send real money during testing.',

                style: TextStyle(fontSize: 12),
              ),
            ],

            const SizedBox(height: 16),

            copyAmountButton(
              expense,
              available,
            ),

            // ================= EXTERNAL WALLET BUTTONS =================

            if (isLocalWallet(selectedMethod)) ...[
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,

                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        methodColor(selectedMethod),

                    foregroundColor: Colors.white,

                    padding:
                        const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),

                  onPressed:
                      launching || submitting
                          ? null
                          : () => openExternalWallet(
                                selectedMethod,
                              ),

                  icon: const Icon(
                    Icons.open_in_new,
                  ),

                  label: Text(
                    launching
                        ? 'Opening...'
                        : 'Open ${methodName(selectedMethod)} Website',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Mobile Wallet App',

                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              Wrap(
                spacing: 8,

                runSpacing: 8,

                children: [
                  OutlinedButton.icon(
                    onPressed: submitting
                        ? null
                        : () => openWalletAppListing(
                              selectedMethod,
                              false,
                            ),

                    icon: const Icon(Icons.android),

                    label: const Text('Google Play'),
                  ),

                  OutlinedButton.icon(
                    onPressed: submitting
                        ? null
                        : () => openWalletAppListing(
                              selectedMethod,
                              true,
                            ),

                    icon: const Icon(
                      Icons.phone_iphone,
                    ),

                    label: const Text('App Store'),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Text(
                'If the wallet app is already installed, '
                'open it manually on your mobile device. '
                'The links above open official websites '
                'or app listings, not a direct money '
                'transfer screen.',

                style: TextStyle(fontSize: 12),
              ),
            ],

            if (selectedMethod ==
                PaymentMethod.bankTransfer) ...[
              const SizedBox(height: 12),

              const Text(
                'Use your own banking application '
                'for external transfers. No bank login '
                'details are required here.',

                style: TextStyle(fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= PAYMENT INSTRUCTIONS =================

  Widget paymentInstructions() {
    final colors =
        Theme.of(context).colorScheme;

    final cash =
        selectedMethod == PaymentMethod.cash;

    final steps = cash
        ? [
            'Choose the cash payment amount.',
            'Record the simulated cash payment.',
            'Submit for recipient approval.',
          ]
        : [
            'Check the recipient account details.',
            'Copy the account number and amount.',
            'Use the external payment service.',
            'Enter a simulated transaction reference.',
            'Submit for recipient approval.',
          ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            const Text(
              'Payment Instructions',

              style: TextStyle(
                fontSize: 17,

                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            for (int i = 0; i < steps.length; i++)
              Padding(
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 7,
                ),

                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,

                      backgroundColor:
                          colors.primaryContainer,

                      child: Text(
                        '${i + 1}',

                        style: TextStyle(
                          fontSize: 12,

                          color:
                              colors.onPrimaryContainer,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(steps[i]),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================= PAYMENT UNAVAILABLE =================

  Widget unavailableScreen(
    String title,
    String subtitle,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settle Up'),
      ),

      body: ScreenBody(
        children: [
          const SizedBox(height: 40),

          const Icon(
            Icons.info_outline,

            size: 64,
          ),

          const SizedBox(height: 16),

          Text(
            title,

            textAlign: TextAlign.center,

            style: Theme.of(context)
                .textTheme.headlineSmall,
          ),

          const SizedBox(height: 8),

          Text(
            subtitle,

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 24),

          PrimaryButton(
            label: 'Go Back',

            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
        ],
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user =
        ref.watch(appUserProvider);

    final expenses =
        ref.watch(expensesProvider);

    final groups =
        ref.watch(groupsProvider);

    final calculator = ref.watch(
      balanceCalculatorProvider,
    );

    final colors =
        Theme.of(context).colorScheme;

    final expense = expenses
        .where((e) => e.id == widget.expenseId)
        .firstOrNull;

    // ================= ACCESS VALIDATION =================

    if (user == null) {
      return unavailableScreen(
        'Please Log In',

        'You must log in before submitting a payment.',
      );
    }

    if (expense == null) {
      return unavailableScreen(
        'Expense Not Found',

        'This expense is no longer available.',
      );
    }

    if (expense.payer == user.memberKey ||
        !expense.people.contains(user.memberKey)) {
      return unavailableScreen(
        'Payment Not Required',

        'You do not owe money for this expense.',
      );
    }

    final remaining =
        calculator.remainingShare(
      expense,
      user.memberKey,
    );

    final available =
        calculator.availableToPay(
      expense,
      user.memberKey,
    );

    if (remaining == 0 && !submitting) {
      return unavailableScreen(
        'Debt Fully Settled',

        'There is no outstanding debt '
        'for this expense.',
      );
    }

    if (available == 0 && !submitting) {
      return unavailableScreen(
        'Awaiting Approval',

        'Wait for your pending payment request to be reviewed.',
      );
    }

    // ================= GET RECIPIENT ACCOUNT =================

    final recipientDetails = ref.watch(
      recipientPaymentDetailsProvider(
        expense.id,
      ),
    );

    final group = groups
        .where((g) => g.id == expense.groupId)
        .firstOrNull;

    final enteredAmount = parseAmount(
      amountController.text,
    );

    final validAmount =
        enteredAmount != null &&
        enteredAmount <= available;

    final requiresReference =
        selectedMethod != PaymentMethod.cash;

    final methodAvailable =
        supportsCurrency(
      selectedMethod,
      expense.currency,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settle Up'),

        actions: [
          IconButton(
            tooltip: 'Payment History',

            icon: const Icon(Icons.history),

            onPressed: submitting
                ? null
                : () {
                    context.push(
                      '/payment-history',
                    );
                  },
          ),
        ],
      ),

      body: ScreenBody(
        children: [
          // ================= HEADER =================
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,

                  backgroundColor:
                      colors.primaryContainer,

                  child: Icon(
                    Icons.account_balance_wallet_outlined,

                    size: 42,

                    color:
                        colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  'Make a Payment',

                  style: Theme.of(context)
                      .textTheme.headlineSmall
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  expense.title,

                  style: Theme.of(context)
                      .textTheme.titleMedium,
                ),

                Text(
                  group?.name ?? 'Unknown Group',
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          paymentSummary(
            expense,
            user.memberKey,
            calculator,
          ),

          const SizedBox(height: 20),

          // ================= DEMO WARNING =================

          const AppCard(
            title: 'Development Mode',

            subtitle:
                'Use fictional account information '
                'and simulated transactions only. '
                'No real money is transferred by this app.',

            icon: Icons.info_outline,
          ),

          const SizedBox(height: 20),

          // ================= PAYMENT FORM =================

          Form(
            key: formKey,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const SectionTitle(
                  title: 'Payment Amount',
                ),

                TextFormField(
                  controller:
                      amountController,

                  enabled: !submitting,

                  keyboardType:
                      const TextInputType
                          .numberWithOptions(
                    decimal: true,
                  ),

                  decoration: InputDecoration(
                    labelText: 'Enter amount',

                    prefixText:
                        '${expense.currency} ',

                    prefixIcon: const Icon(
                      Icons.payments_outlined,
                    ),

                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(16),
                    ),
                  ),

                  validator: (value) {
                    final cents = parseAmount(
                      value ?? '',
                    );

                    if (cents == null) {
                      return 'Enter a valid positive amount';
                    }

                    if (cents > available) {
                      return 'Amount exceeds available debt';
                    }

                    return null;
                  },

                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,

                  runSpacing: 8,

                  children: [
                    OutlinedButton(
                      onPressed:
                          submitting ||
                          available < 2
                              ? null
                              : () => selectAmount(
                                    available ~/ 2,
                                  ),

                      child: const Text('Pay 50%'),
                    ),

                    OutlinedButton(
                      onPressed:
                          submitting ||
                          available == 0
                              ? null
                              : () => selectAmount(
                                    available,
                                  ),

                      child: const Text('Pay Full'),
                    ),
                  ],
                ),

                if (validAmount) ...[
                  const SizedBox(height: 8),

                  Text(
                    'Debt after this payment is approved: '
                    '${expense.currency} '
                    '${money(remaining - enteredAmount!)}',

                    style: const TextStyle(
                      color: Color(0xFF16A34A),

                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // ================= PAYMENT METHODS =================

                const SectionTitle(
                  title: 'Payment Method',
                ),

                for (final method
                    in PaymentMethod.values)
                  paymentMethodCard(
                    method,
                    expense.currency,
                    recipientDetails,
                  ),

                const SizedBox(height: 20),

                // ================= RECIPIENT ACCOUNT DETAILS =================

                const SectionTitle(
                  title: 'Recipient Information',
                ),

                recipientAccountCard(
                  expense,
                  recipientDetails,
                  available,
                ),

                const SizedBox(height: 16),

                paymentInstructions(),

                const SizedBox(height: 20),

                // ================= TRANSACTION REFERENCE =================

                if (requiresReference) ...[
                  const SectionTitle(
                    title: 'Transaction Reference',
                  ),

                  TextFormField(
                    controller:
                        referenceController,

                    enabled: !submitting,

                    maxLength: 80,

                    decoration: InputDecoration(
                      labelText: 'Transaction ID',

                      hintText:
                          'Enter transaction reference',

                      prefixIcon: const Icon(
                        Icons.receipt_long_outlined,
                      ),

                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(16),
                      ),
                    ),

                    validator: (value) {
                      if (!RegExp(r'^[a-zA-Z0-9_-]{3,80}$').hasMatch((value ?? '').trim())) {
                        return 'Enter 3–80 letters, digits, hyphens or underscores';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 12),
                ],

                // ================= PAYMENT NOTE =================

                const SectionTitle(
                  title: 'Payment Note',
                ),

                TextFormField(
                  controller: noteController,

                  enabled: !submitting,

                  maxLines: 3,

                  maxLength: 200,

                  decoration: InputDecoration(
                    labelText: 'Note (Optional)',

                    hintText:
                        'Add additional payment information',

                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ================= APPROVAL INFORMATION =================

          Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: colors.tertiaryContainer,

              borderRadius:
                  BorderRadius.circular(16),
            ),

            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Icon(
                  Icons.info_outline,

                  color:
                      colors.onTertiaryContainer,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Your payment will remain pending '
                    'until ${expense.payer} approves it. '
                    'Pending payments do not reduce debt.',

                    style: TextStyle(
                      color:
                          colors.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ================= SUBMIT BUTTON =================

          SizedBox(
            width: double.infinity,

            child: FilledButton.icon(
              onPressed:
                  submitting ||
                  !validAmount ||
                  !methodAvailable
                      ? null
                      : submitPayment,

              icon: submitting
                  ? const SizedBox(
                      width: 20,

                      height: 20,

                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.send_outlined,
                    ),

              label: Text(
                submitting
                    ? 'Submitting...'
                    : 'Submit Payment Request',
              ),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'This application records payment '
            'information. It does not transfer money, '
            'verify bank accounts or independently '
            'verify transactions.',

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
