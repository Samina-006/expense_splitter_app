
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/biometric_service.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class PaymentSettingsScreen extends ConsumerStatefulWidget {
  const PaymentSettingsScreen({super.key});

  @override
  ConsumerState<PaymentSettingsScreen> createState() =>
      _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState
    extends ConsumerState<PaymentSettingsScreen> {

  final formKey = GlobalKey<FormState>();

  // ================= JAZZCASH CONTROLLERS =================

  final jazzCashNumberController =
      TextEditingController();

  final jazzCashTitleController =
      TextEditingController();

  // ================= EASYPAISA CONTROLLERS =================

  final easyPaisaNumberController =
      TextEditingController();

  final easyPaisaTitleController =
      TextEditingController();

  // ================= BANK CONTROLLERS =================

  final bankNameController =
      TextEditingController();

  final bankTitleController =
      TextEditingController();

  final bankAccountController =
      TextEditingController();

  final bankIbanController =
      TextEditingController();

  // ================= SCREEN STATE =================

  bool showJazzCash = false;

  bool showEasyPaisa = false;

  bool showBankAccount = false;

  bool showIban = false;

  bool saving = false;

  String? initialUserEmail;

  PaymentDetails originalDetails =
      const PaymentDetails();

  // ================= INITIALIZE SCREEN =================

  @override
  void initState() {
    super.initState();

    final user = ref.read(appUserProvider);

    initialUserEmail = user?.email;

    originalDetails =
        user?.paymentDetails ??
        const PaymentDetails();

    loadDetails(originalDetails);
  }

  // ================= LOAD EXISTING DETAILS =================

  void loadDetails(PaymentDetails details) {
    jazzCashNumberController.text =
        details.jazzCashNumber;

    jazzCashTitleController.text =
        details.jazzCashAccountTitle;

    easyPaisaNumberController.text =
        details.easyPaisaNumber;

    easyPaisaTitleController.text =
        details.easyPaisaAccountTitle;

    bankNameController.text =
        details.bankName;

    bankTitleController.text =
        details.bankAccountTitle;

    bankAccountController.text =
        details.bankAccountNumber;

    bankIbanController.text =
        details.bankIban;
  }

  // ================= DISPOSE CONTROLLERS =================

  @override
  void dispose() {
    jazzCashNumberController.dispose();
    jazzCashTitleController.dispose();

    easyPaisaNumberController.dispose();
    easyPaisaTitleController.dispose();

    bankNameController.dispose();
    bankTitleController.dispose();
    bankAccountController.dispose();
    bankIbanController.dispose();

    super.dispose();
  }

  // ================= HELPER FUNCTIONS =================

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }

  void refresh() {
    setState(() {});
  }

  bool get hasChanges {
    return
        jazzCashNumberController.text.trim() !=
            originalDetails.jazzCashNumber ||

        jazzCashTitleController.text.trim() !=
            originalDetails.jazzCashAccountTitle ||

        easyPaisaNumberController.text.trim() !=
            originalDetails.easyPaisaNumber ||

        easyPaisaTitleController.text.trim() !=
            originalDetails.easyPaisaAccountTitle ||

        bankNameController.text.trim() !=
            originalDetails.bankName ||

        bankTitleController.text.trim() !=
            originalDetails.bankAccountTitle ||

        bankAccountController.text.trim() !=
            originalDetails.bankAccountNumber ||

        bankIbanController.text.trim() !=
            originalDetails.bankIban;
  }

  bool get hasJazzCashInput {
    return jazzCashNumberController.text
            .trim()
            .isNotEmpty ||
        jazzCashTitleController.text
            .trim()
            .isNotEmpty;
  }

  bool get hasEasyPaisaInput {
    return easyPaisaNumberController.text
            .trim()
            .isNotEmpty ||
        easyPaisaTitleController.text
            .trim()
            .isNotEmpty;
  }

  bool get hasBankInput {
    return bankNameController.text
            .trim()
            .isNotEmpty ||

        bankTitleController.text
            .trim()
            .isNotEmpty ||

        bankAccountController.text
            .trim()
            .isNotEmpty ||

        bankIbanController.text
            .trim()
            .isNotEmpty;
  }

  // ================= SAVE PAYMENT DETAILS =================

  Future<void> saveDetails() async {
    if (saving) return;

    FocusScope.of(context).unfocus();

    final user = ref.read(appUserProvider);

    if (user == null ||
        user.email != initialUserEmail) {
      message('Your login has changed. Please reopen settings.');
      return;
    }

    if (!formKey.currentState!.validate()) {
      message('Please correct the highlighted fields');
      return;
    }

    if (!hasChanges) {
      message('No changes to save');
      return;
    }

    // Snapshot the form values before confirmation.

    final jazzNumber =
        jazzCashNumberController.text;

    final jazzTitle =
        jazzCashTitleController.text;

    final easyNumber =
        easyPaisaNumberController.text;

    final easyTitle =
        easyPaisaTitleController.text;

    final bankName =
        bankNameController.text;

    final bankTitle =
        bankTitleController.text;

    final bankAccount =
        bankAccountController.text;

    final bankIban =
        bankIbanController.text;

    setState(() {
      saving = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'Save Payment Details?',
          ),

          content: const Text(
            'Your receiving account details are stored privately in your Firebase account. '
            'Make sure the account information is correct.\n\n'
            'Share receiving details for a particular expense from its detail screen. '
            'Only use fictional account details.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },

              child: const Text('Save Details'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) {
        return;
      }

      final currentUser =
          ref.read(appUserProvider);

      if (currentUser == null ||
          currentUser.email != initialUserEmail) {
        message('Your login has changed');
        return;
      }

      final biometricAllowed = await BiometricService().authenticateIfEnabled(
        currentUser.email,
        reason: 'Verify your identity before changing receiving account details',
      );
      if (!mounted) return;
      if (!biometricAllowed) {
        message('Biometric verification is required to change payment details.');
        return;
      }

      final notifier =
          ref.read(appUserProvider.notifier);

      final error = await notifier.updatePaymentDetails(
        jazzCashNumber: jazzNumber,

        jazzCashAccountTitle: jazzTitle,

        easyPaisaNumber: easyNumber,

        easyPaisaAccountTitle: easyTitle,

        bankName: bankName,

        bankAccountTitle: bankTitle,

        bankAccountNumber: bankAccount,

        bankIban: bankIban,
      );

      if (!mounted) return;
      if (error != null) {
        message(error);
        return;
      }

      final updatedUser =
          ref.read(appUserProvider);

      if (!mounted || updatedUser == null) {
        return;
      }

      setState(() {
        originalDetails =
            updatedUser.paymentDetails;

        loadDetails(originalDetails);

        showJazzCash = false;

        showEasyPaisa = false;

        showBankAccount = false;

        showIban = false;
      });

      message(
        'Payment details saved successfully',
      );

    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  // ================= REMOVE PAYMENT METHOD =================

  Future<void> removeMethod(String method) async {
    if (saving) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Remove $method?',
        ),

        content: Text(
          'The $method fields will be cleared. '
          'Press Save Payment Details afterward '
          'to apply the changes.',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                false,
              );
            },

            child: const Text('Cancel'),
          ),

          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  Theme.of(dialogContext)
                      .colorScheme
                      .error,

              foregroundColor:
                  Theme.of(dialogContext)
                      .colorScheme
                      .onError,
            ),

            onPressed: () {
              Navigator.pop(
                dialogContext,
                true,
              );
            },

            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) {
      return;
    }

    setState(() {
      if (method == 'JazzCash') {
        jazzCashNumberController.clear();

        jazzCashTitleController.clear();

        showJazzCash = false;

      } else if (method == 'Easypaisa') {
        easyPaisaNumberController.clear();

        easyPaisaTitleController.clear();

        showEasyPaisa = false;

      } else if (method == 'Bank Transfer') {
        bankNameController.clear();

        bankTitleController.clear();

        bankAccountController.clear();

        bankIbanController.clear();

        showBankAccount = false;

        showIban = false;
      }
    });

    formKey.currentState?.validate();

    message(
      '$method cleared. Save to apply changes.',
    );
  }

  // ================= CLEAR ALL DETAILS =================

  Future<void> clearAllDetails() async {
    if (saving) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Clear All Payment Details?',
        ),

        content: const Text(
          'All JazzCash, Easypaisa and bank account '
          'fields will be cleared.\n\n'
          'You must save afterward to apply the changes.',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                false,
              );
            },

            child: const Text('Cancel'),
          ),

          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  Theme.of(dialogContext)
                      .colorScheme
                      .error,
            ),

            onPressed: () {
              Navigator.pop(
                dialogContext,
                true,
              );
            },

            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) {
      return;
    }

    setState(() {
      loadDetails(
        const PaymentDetails(),
      );

      showJazzCash = false;

      showEasyPaisa = false;

      showBankAccount = false;

      showIban = false;
    });

    formKey.currentState?.validate();

    message(
      'All fields cleared. Save to apply changes.',
    );
  }

  // ================= RESET UNSAVED CHANGES =================

  void resetChanges() {
    setState(() {
      loadDetails(originalDetails);

      showJazzCash = false;

      showEasyPaisa = false;

      showBankAccount = false;

      showIban = false;
    });

    formKey.currentState?.validate();

    message('Unsaved changes discarded');
  }

  // ================= HANDLE BACK NAVIGATION =================

  Future<void> leaveScreen() async {
    if (saving) return;

    if (hasChanges) {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'Discard Unsaved Changes?',
          ),

          content: const Text(
            'Your payment details have unsaved changes. '
            'Do you want to leave without saving?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },

              child: const Text(
                'Keep Editing',
              ),
            ),

            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },

              child: const Text('Discard'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) {
        return;
      }
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  // ================= INPUT DECORATION =================

  InputDecoration fieldDecoration(
    String label,
    String hint,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,

      hintText: hint,

      prefixIcon: Icon(icon),

      suffixIcon: suffix,

      filled: true,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  // ================= ACCOUNT TITLE FIELD =================

  Widget titleField({
    required TextEditingController controller,
    required String label,
    required bool Function() requiredField,
  }) {
    return TextFormField(
      controller: controller,

      enabled: !saving,

      textCapitalization:
          TextCapitalization.words,

      maxLength: 80,

      decoration: fieldDecoration(
        label,

        'Enter account title',

        Icons.person_outline,
      ).copyWith(
        counterText: '',
      ),

      validator: (value) {
        if (requiredField() &&
            (value ?? '').trim().isEmpty) {
          return 'Enter the account title';
        }

        return null;
      },

      onChanged: (_) {
        refresh();
      },
    );
  }

  // ================= WALLET NUMBER FIELD =================

  Widget walletNumberField({
    required TextEditingController controller,
    required String label,
    required bool visible,
    required VoidCallback toggleVisibility,
    required bool Function() requiredField,
  }) {
    return TextFormField(
      controller: controller,

      enabled: !saving,

      keyboardType: TextInputType.phone,

      obscureText: !visible,

      enableSuggestions: false,

      autocorrect: false,

      maxLength: 20,

      decoration: fieldDecoration(
        label,

        '03XXXXXXXXX',

        Icons.phone_android,

        suffix: IconButton(
          tooltip: visible
              ? 'Hide number'
              : 'Show number',

          icon: Icon(
            visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),

          onPressed: toggleVisibility,
        ),
      ).copyWith(
        counterText: '',

        helperText:
            'Pakistani mobile number, 03 or +92 format',
      ),

      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(r'[0-9+\s()\-]'),
        ),
      ],

      validator: (value) {
        final number =
            (value ?? '').trim();

        if (number.isEmpty) {
          if (requiredField()) {
            return 'Enter the mobile number';
          }

          return null;
        }

        final notifier =
            ref.read(appUserProvider.notifier);

        if (!notifier.isValidWalletNumber(number)) {
          return 'Enter a valid Pakistani mobile number';
        }

        return null;
      },

      onChanged: (_) {
        refresh();
      },
    );
  }

  // ================= CONFIGURATION STATUS =================

  Widget configurationStatus(bool configured) {
    final colors =
        Theme.of(context).colorScheme;

    final color = configured
        ? const Color(0xFF16A34A)
        : colors.outline;

    return Row(
      mainAxisSize: MainAxisSize.min,

      children: [
        Icon(
          configured
              ? Icons.check_circle_outline
              : Icons.info_outline,

          color: color,

          size: 15,
        ),

        const SizedBox(width: 5),

        Text(
          configured
              ? 'Configured'
              : 'Not configured',

          style: TextStyle(
            color: color,

            fontSize: 12,

            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ================= ACCOUNT SECTION HEADER =================

  Widget accountHeader({
    required String title,
    required String abbreviation,
    required Color color,
    required bool configured,
    required bool canRemove,
    IconData? icon,
  }) {
    return Row(
      children: [
        Container(
          height: 48,

          width: 48,

          decoration: BoxDecoration(
            color: color,

            borderRadius:
                BorderRadius.circular(14),
          ),

          child: Center(
            child: icon != null
                ? Icon(
                    icon,

                    color: Colors.white,

                    size: 26,
                  )
                : Text(
                    abbreviation,

                    style: const TextStyle(
                      color: Colors.white,

                      fontSize: 17,

                      fontWeight: FontWeight.bold,
                    ),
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
                title,

                style: const TextStyle(
                  fontSize: 18,

                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              configurationStatus(configured),
            ],
          ),
        ),

        if (canRemove)
          IconButton(
            tooltip: 'Remove $title',

            icon: Icon(
              Icons.delete_outline,

              color: Theme.of(context)
                  .colorScheme
                  .error,
            ),

            onPressed: saving
                ? null
                : () => removeMethod(title),
          ),
      ],
    );
  }

  // ================= OVERVIEW CARD =================

  Widget overviewCard(PaymentDetails details) {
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

        borderRadius:
            BorderRadius.circular(24),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,

            color: Colors.white,

            size: 36,
          ),

          const SizedBox(height: 12),

          const Text(
            'Receiving Accounts',

            style: TextStyle(
              color: Colors.white,

              fontSize: 22,

              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Manage how other members can pay you.',

            style: TextStyle(
              color: Colors.white70,

              fontSize: 13,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            '${details.configuredMethods} of 3 '
            'methods configured',

            style: const TextStyle(
              color: Colors.white,

              fontSize: 16,

              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius:
                BorderRadius.circular(12),

            child: LinearProgressIndicator(
              value:
                  details.configuredMethods / 3,

              minHeight: 8,

              backgroundColor: Colors.white24,

              valueColor:
                  const AlwaysStoppedAnimation<Color>(
                Color(0xFF86EFAC),
              ),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Configure the accounts you want to use '
            'for receiving payments.',

            style: TextStyle(
              color: Colors.white70,

              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ================= JAZZCASH SETTINGS =================

  Widget jazzCashCard(PaymentDetails details) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            accountHeader(
              title: 'JazzCash',

              abbreviation: 'JC',

              color: const Color(0xFFC62828),

              configured: details.hasJazzCash,

              canRemove: hasJazzCashInput,
            ),

            const SizedBox(height: 12),

            const Divider(),

            const SizedBox(height: 12),

            const Text(
              'Receive payments through your '
              'JazzCash mobile wallet.',
            ),

            const SizedBox(height: 16),

            titleField(
              controller:
                  jazzCashTitleController,

              label: 'JazzCash Account Title',

              requiredField:
                  () => hasJazzCashInput,
            ),

            const SizedBox(height: 16),

            walletNumberField(
              controller:
                  jazzCashNumberController,

              label: 'JazzCash Mobile Number',

              visible: showJazzCash,

              requiredField:
                  () => hasJazzCashInput,

              toggleVisibility: () {
                setState(() {
                  showJazzCash = !showJazzCash;
                });
              },
            ),

            if (details.hasJazzCash) ...[
              const SizedBox(height: 12),

              Text(
                'Saved account: '
                '${details.maskedJazzCash}',

                style: Theme.of(context)
                    .textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= EASYPAISA SETTINGS =================

  Widget easyPaisaCard(PaymentDetails details) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            accountHeader(
              title: 'Easypaisa',

              abbreviation: 'EP',

              color: const Color(0xFF168B48),

              configured: details.hasEasyPaisa,

              canRemove: hasEasyPaisaInput,
            ),

            const SizedBox(height: 12),

            const Divider(),

            const SizedBox(height: 12),

            const Text(
              'Receive payments through your '
              'Easypaisa mobile wallet.',
            ),

            const SizedBox(height: 16),

            titleField(
              controller:
                  easyPaisaTitleController,

              label: 'Easypaisa Account Title',

              requiredField:
                  () => hasEasyPaisaInput,
            ),

            const SizedBox(height: 16),

            walletNumberField(
              controller:
                  easyPaisaNumberController,

              label: 'Easypaisa Mobile Number',

              visible: showEasyPaisa,

              requiredField:
                  () => hasEasyPaisaInput,

              toggleVisibility: () {
                setState(() {
                  showEasyPaisa =
                      !showEasyPaisa;
                });
              },
            ),

            if (details.hasEasyPaisa) ...[
              const SizedBox(height: 12),

              Text(
                'Saved account: '
                '${details.maskedEasyPaisa}',

                style: Theme.of(context)
                    .textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= BANK TRANSFER SETTINGS =================

  Widget bankTransferCard(
    PaymentDetails details,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            accountHeader(
              title: 'Bank Transfer',

              abbreviation: 'BT',

              color: const Color(0xFF245B91),

              configured:
                  details.hasBankTransfer,

              canRemove: hasBankInput,

              icon:
                  Icons.account_balance_outlined,
            ),

            const SizedBox(height: 12),

            const Divider(),

            const SizedBox(height: 12),

            const Text(
              'Add a bank account number or '
              'Pakistani IBAN for bank transfers.',
            ),

            const SizedBox(height: 16),

            // ================= BANK NAME =================

            TextFormField(
              controller: bankNameController,

              enabled: !saving,

              maxLength: 80,

              textCapitalization:
                  TextCapitalization.words,

              decoration: fieldDecoration(
                'Bank Name',

                'Enter bank name',

                Icons.account_balance_outlined,
              ).copyWith(
                counterText: '',
              ),

              validator: (value) {
                if (hasBankInput &&
                    (value ?? '').trim().isEmpty) {
                  return 'Enter the bank name';
                }

                return null;
              },

              onChanged: (_) {
                refresh();
              },
            ),

            const SizedBox(height: 16),

            // ================= ACCOUNT TITLE =================

            titleField(
              controller:
                  bankTitleController,

              label: 'Bank Account Title',

              requiredField:
                  () => hasBankInput,
            ),

            const SizedBox(height: 16),

            // ================= ACCOUNT NUMBER =================

            TextFormField(
              controller:
                  bankAccountController,

              enabled: !saving,

              keyboardType:
                  TextInputType.number,

              obscureText:
                  !showBankAccount,

              enableSuggestions: false,

              autocorrect: false,

              maxLength: 40,

              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[0-9\s\-]'),
                ),
              ],

              decoration: fieldDecoration(
                'Bank Account Number',

                'Enter account number',

                Icons.credit_card_outlined,

                suffix: IconButton(
                  tooltip: showBankAccount
                      ? 'Hide account number'
                      : 'Show account number',

                  icon: Icon(
                    showBankAccount
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),

                  onPressed: () {
                    setState(() {
                      showBankAccount =
                          !showBankAccount;
                    });
                  },
                ),
              ).copyWith(
                counterText: '',
              ),

              validator: (value) {
                final number =
                    (value ?? '').trim();

                if (number.isEmpty) {
                  if (hasBankInput &&
                      bankIbanController.text
                          .trim()
                          .isEmpty) {
                    return 'Enter account number or IBAN';
                  }

                  return null;
                }

                final notifier =
                    ref.read(
                      appUserProvider.notifier,
                    );

                if (!notifier.isValidBankAccount(
                  number,
                )) {
                  return 'Enter a valid account number';
                }

                return null;
              },

              onChanged: (_) {
                refresh();
              },
            ),

            const SizedBox(height: 16),

            // ================= IBAN =================

            TextFormField(
              controller: bankIbanController,

              enabled: !saving,

              obscureText: !showIban,

              enableSuggestions: false,

              autocorrect: false,

              textCapitalization:
                  TextCapitalization.characters,

              maxLength: 34,

              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[A-Za-z0-9\s]'),
                ),
              ],

              decoration: fieldDecoration(
                'IBAN',

                'PK followed by account details',

                Icons.numbers,

                suffix: IconButton(
                  tooltip: showIban
                      ? 'Hide IBAN'
                      : 'Show IBAN',

                  icon: Icon(
                    showIban
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),

                  onPressed: () {
                    setState(() {
                      showIban = !showIban;
                    });
                  },
                ),
              ).copyWith(
                counterText: '',

                helperText:
                    'Pakistani IBAN: 24 characters',
              ),

              validator: (value) {
                final iban =
                    (value ?? '').trim();

                if (iban.isEmpty) {
                  if (hasBankInput &&
                      bankAccountController.text
                          .trim()
                          .isEmpty) {
                    return 'Enter IBAN or account number';
                  }

                  return null;
                }

                final notifier =
                    ref.read(
                      appUserProvider.notifier,
                    );

                if (!notifier.isValidIban(iban)) {
                  return 'Enter a valid Pakistani IBAN';
                }

                return null;
              },

              onChanged: (_) {
                refresh();
              },
            ),

            const SizedBox(height: 12),

            const Text(
              'You can provide an account number, '
              'an IBAN, or both.',

              style: TextStyle(
                fontSize: 12,
              ),
            ),

            if (details.hasBankTransfer) ...[
              const SizedBox(height: 12),

              const Divider(),

              Text(
                'Saved bank: ${details.bankName}',

                style: Theme.of(context)
                    .textTheme.bodySmall,
              ),

              if (details.bankAccountNumber.isNotEmpty)
                Text(
                  'Account: '
                  '${details.maskedBankAccount}',

                  style: Theme.of(context)
                      .textTheme.bodySmall,
                ),

              if (details.bankIban.isNotEmpty)
                Text(
                  'IBAN: ${details.maskedIban}',

                  style: Theme.of(context)
                      .textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= UNSAVED CHANGES CARD =================

  Widget unsavedChangesCard() {
    final colors =
        Theme.of(context).colorScheme;

    return Card(
      color: colors.tertiaryContainer,

      child: Padding(
        padding: const EdgeInsets.all(14),

        child: Row(
          children: [
            Icon(
              Icons.edit_note,

              color: colors.onTertiaryContainer,

              size: 28,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                'You have unsaved changes.',

                style: TextStyle(
                  color: colors.onTertiaryContainer,

                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            TextButton(
              onPressed: saving
                  ? null
                  : resetChanges,

              child: const Text('Reset'),
            ),
          ],
        ),
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    final details = ref.watch(
      paymentDetailsProvider,
    );

    final colors =
        Theme.of(context).colorScheme;

    // ================= LOGIN VALIDATION =================

    if (user == null ||
        user.email != initialUserEmail) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Payment Settings',
          ),
        ),

        body: ScreenBody(
          children: [
            const SizedBox(height: 40),

            const Icon(
              Icons.lock_outline,

              size: 60,
            ),

            const SizedBox(height: 16),

            const Center(
              child: Text(
                'Please reopen payment settings '
                'from your signed-in profile.',
              ),
            ),

            const SizedBox(height: 16),

            PrimaryButton(
              label: user == null
                  ? 'Go to Login'
                  : 'Go to Profile',

              onPressed: () {
                context.go(
                  user == null
                      ? '/'
                      : '/profile',
                );
              },
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: !hasChanges && !saving,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !saving) {
          leaveScreen();
        }
      },

      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Payment Settings',
          ),

          leading: IconButton(
            tooltip: 'Back',

            icon: const Icon(
              Icons.arrow_back,
            ),

            onPressed: saving
                ? null
                : leaveScreen,
          ),

          actions: [
            if (hasChanges)
              IconButton(
                tooltip: 'Reset unsaved changes',

                icon: const Icon(
                  Icons.refresh,
                ),

                onPressed: saving
                    ? null
                    : resetChanges,
              ),

            const SizedBox(width: 8),
          ],
        ),

        body: ScreenBody(
          children: [
            Form(
              key: formKey,

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [

                  // ================= OVERVIEW =================

                  overviewCard(details),

                  const SizedBox(height: 16),

                  // ================= SECURITY NOTICE =================

                  const AppCard(
                    title: 'Private Payment Settings',

                    subtitle:
                        'Use fictional receiving account '
                        'details during development. Never '
                        'enter wallet PINs, passwords or OTPs.',

                    icon:
                        Icons.verified_user_outlined,
                  ),

                  const SizedBox(height: 16),

                  // ================= UNSAVED CHANGES =================

                  if (hasChanges) ...[
                    unsavedChangesCard(),

                    const SizedBox(height: 12),
                  ],

                  // ================= ACCOUNT SETTINGS =================

                  const SectionTitle(
                    title: 'Payment Methods',
                  ),

                  jazzCashCard(details),

                  const SizedBox(height: 12),

                  easyPaisaCard(details),

                  const SizedBox(height: 12),

                  bankTransferCard(details),

                  const SizedBox(height: 24),

                  // ================= SAVE BUTTON =================

                  SizedBox(
                    width: double.infinity,

                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),

                      onPressed:
                          saving || !hasChanges
                              ? null
                              : saveDetails,

                      icon: saving
                          ? const SizedBox(
                              height: 18,

                              width: 18,

                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.save_outlined,
                            ),

                      label: Text(
                        saving
                            ? 'Saving...'
                            : 'Save Payment Details',
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ================= CLEAR ALL BUTTON =================

                  if (hasJazzCashInput ||
                      hasEasyPaisaInput ||
                      hasBankInput)
                    SizedBox(
                      width: double.infinity,

                      child: OutlinedButton.icon(
                        style:
                            OutlinedButton.styleFrom(
                          foregroundColor:
                              colors.error,
                        ),

                        onPressed: saving
                            ? null
                            : clearAllDetails,

                        icon: const Icon(
                          Icons.delete_sweep_outlined,
                        ),

                        label: const Text(
                          'Clear All Payment Details',
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // ================= PRIVACY INFORMATION =================

                  const AppCard(
                    title: 'How Your Details Are Used',

                    subtitle:
                        'Receiving account information helps '
                        'members pay you outside the application. '
                        'Saving details does not connect or '
                        'authenticate your wallet or bank account.',

                    icon: Icons.privacy_tip_outlined,
                  ),

                  const SizedBox(height: 12),

                  const Center(
                    child: Text(
                      'Payment details are currently stored '
                      'in local application memory and will '
                      'be lost when the application restarts.',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
