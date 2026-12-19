
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/payment_provider.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';
import '../widgets/bottom_nav.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  // ================= LOGOUT =================

  Future<void> logout(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Logout'),

        content: const Text(
          'Are you sure you want to logout?',
        ),

        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),

            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      final error = await ref.read(appUserProvider.notifier).logout();
      if (!context.mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        return;
      }

      context.go('/');
    }
  }

  // ================= USER INITIALS =================

  String initials(String name) {
    final cleaned = name.trim();

    if (cleaned.isEmpty) return '?';

    final parts = cleaned.split(RegExp(r'\s+'));

    if (parts.length > 1) {
      return '${parts.first[0]}${parts.last[0]}'
          .toUpperCase();
    }

    return cleaned[0].toUpperCase();
  }

  // ================= PROFILE HEADER =================

  Widget profileHeader(
    BuildContext context,
    AppUser? user,
  ) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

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
        children: [
          CircleAvatar(
            radius: 48,

            backgroundColor: Colors.white,

            child: Text(
              initials(user?.name ?? 'Guest'),

              style: const TextStyle(
                fontSize: 32,

                fontWeight: FontWeight.bold,

                color: Color(0xFF12365B),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            user?.name ?? 'Guest User',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white,

              fontSize: 24,

              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            user?.email ?? 'Not logged in',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: Colors.white70,

              fontSize: 14,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 7,
            ),

            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.15,
              ),

              borderRadius: BorderRadius.circular(20),
            ),

            child: Row(
              mainAxisSize: MainAxisSize.min,

              children: [
                Icon(
                  user == null
                      ? Icons.person_outline
                      : Icons.check_circle_outline,

                  color: Colors.white,

                  size: 16,
                ),

                const SizedBox(width: 6),

                Text(
                  user == null
                      ? 'Guest Account'
                      : 'Signed-in Account',

                  style: const TextStyle(
                    color: Colors.white,

                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= WALLET STATUS ROW =================

  Widget walletStatusRow(
    BuildContext context, {
    required String name,
    required IconData icon,
    required Color brandColor,
    required bool configured,
    required String maskedNumber,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
      ),

      child: Row(
        children: [
          Container(
            width: 42,

            height: 42,

            decoration: BoxDecoration(
              color: brandColor.withValues(
                alpha: 0.12,
              ),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(
              icon,

              color: brandColor,

              size: 23,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  name,

                  style: const TextStyle(
                    fontWeight: FontWeight.w600,

                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  configured
                      ? maskedNumber
                      : 'Not configured',

                  style: Theme.of(context)
                      .textTheme.bodySmall,
                ),
              ],
            ),
          ),

          Icon(
            configured
                ? Icons.check_circle
                : Icons.circle_outlined,

            color: configured
                ? const Color(0xFF16A34A)
                : colors.outline,

            size: 21,
          ),
        ],
      ),
    );
  }

  // ================= PAYMENT SETTINGS CARD =================

  Widget paymentSettingsCard(
    BuildContext context,
    PaymentDetails details,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),

              onTap: () {
                context.push('/payment-settings');
              },

              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                ),

                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,

                      backgroundColor:
                          colors.primaryContainer,

                      child: Icon(
                        Icons.account_balance_wallet_outlined,

                        color: colors.onPrimaryContainer,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'Payment Settings',

                            style: TextStyle(
                              fontSize: 17,

                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            '${details.configuredMethods} '
                            'of 3 payment methods configured',

                            style: Theme.of(context)
                                .textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons.chevron_right,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Configuration progress

            ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: LinearProgressIndicator(
                value: details.configuredMethods / 3,

                minHeight: 7,

                backgroundColor:
                    colors.surfaceContainerHighest,

                valueColor:
                    const AlwaysStoppedAnimation<Color>(
                  Color(0xFF16A34A),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Divider(),

            // JazzCash information

            walletStatusRow(
              context,

              name: 'JazzCash',

              icon: Icons.phone_android,

              brandColor: const Color(0xFFC62828),

              configured: details.hasJazzCash,

              maskedNumber: details.maskedJazzCash,
            ),

            const Divider(),

            // Easypaisa information

            walletStatusRow(
              context,

              name: 'Easypaisa',

              icon: Icons.account_balance_wallet_outlined,

              brandColor: const Color(0xFF168B48),

              configured: details.hasEasyPaisa,

              maskedNumber: details.maskedEasyPaisa,
            ),

            const Divider(),

            // Bank transfer information

            walletStatusRow(
              context,

              name: 'Bank Transfer',

              icon: Icons.account_balance_outlined,

              brandColor: const Color(0xFF245B91),

              configured: details.hasBankTransfer,

              maskedNumber: details.hasBankTransfer
                  ? '${details.bankName} • '
                      '${details.bankAccountNumber.isNotEmpty
                          ? details.maskedBankAccount
                          : details.maskedIban}'
                  : 'Not configured',
            ),

            const SizedBox(height: 12),

            // Manage payment accounts button

            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                onPressed: () {
                  context.push('/payment-settings');
                },

                icon: const Icon(
                  Icons.edit_outlined,
                ),

                label: Text(
                  details.hasAnyPaymentMethod
                      ? 'Manage Payment Accounts'
                      : 'Add Payment Accounts',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= NAVIGATION CARD =================

  Widget navigationCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        leading: CircleAvatar(
          radius: 24,

          backgroundColor: colors.primaryContainer,

          child: Icon(
            icon,

            color: colors.onPrimaryContainer,
          ),
        ),

        title: Text(
          title,

          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),

        subtitle: Text(subtitle),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            if (badgeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),

                decoration: BoxDecoration(
                  color: colors.error,

                  borderRadius: BorderRadius.circular(20),
                ),

                child: Text(
                  badgeCount > 99
                      ? '99+'
                      : '$badgeCount',

                  style: TextStyle(
                    color: colors.onError,

                    fontSize: 12,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

            const SizedBox(width: 6),

            const Icon(Icons.chevron_right),
          ],
        ),

        onTap: onTap,
      ),
    );
  }

  // ================= MAIN PROFILE SCREEN =================

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final user = ref.watch(appUserProvider);

    final details = ref.watch(
      paymentDetailsProvider,
    );

    final payments = ref.watch(
      paymentsProvider,
    );

    final darkMode = ref.watch(
      settingsProvider,
    );

    final colors = Theme.of(context).colorScheme;

    // ================= PAYMENT COUNTERS =================

    final pendingCount = user == null
        ? 0
        : payments.where(
            (payment) =>
                payment.receiver == user.memberKey &&
                payment.isPending,
          ).length;

    final paymentCount = user == null
        ? 0
        : payments.where(
            (payment) =>
                payment.sender == user.memberKey ||
                payment.receiver == user.memberKey,
          ).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),

      bottomNavigationBar:
          const BottomNav(index: 3),

      body: ScreenBody(
        children: [

          // ================= PROFILE HEADER =================

          profileHeader(
            context,
            user,
          ),

          const SizedBox(height: 20),

          // ================= ACCOUNT INFORMATION =================

          const SectionTitle(
            title: 'Account Information',
          ),

          AppCard(
            title: 'Full Name',

            subtitle: user?.name ?? 'Guest',

            icon: Icons.person_outline,
          ),

          AppCard(
            title: 'Email Address',

            subtitle: user?.email ?? '',

            icon: Icons.email_outlined,
          ),

          const SizedBox(height: 16),

          // ================= PAYMENT MANAGEMENT =================

          if (user != null) ...[
            const SectionTitle(
              title: 'Payment Management',
            ),

            paymentSettingsCard(
              context,
              details,
            ),

            const SizedBox(height: 8),

            // Payment History shortcut

            navigationCard(
              context,

              title: 'Payment History',

              subtitle: paymentCount == 0
                  ? 'View sent and received payments'
                  : '$paymentCount payment record(s)',

              icon: Icons.history,

              onTap: () {
                context.push('/payment-history');
              },
            ),

            const SizedBox(height: 8),

            // Payment Approvals shortcut

            navigationCard(
              context,

              title: 'Payment Approvals',

              subtitle: pendingCount > 0
                  ? '$pendingCount payment request(s) '
                      'awaiting approval'
                  : 'Review incoming payment requests',

              icon: Icons.fact_check_outlined,

              badgeCount: pendingCount,

              onTap: () {
                context.push('/payment-approvals');
              },
            ),

            const SizedBox(height: 20),
          ],

          // ================= APPLICATION SETTINGS =================

          const SectionTitle(
            title: 'Preferences',
          ),

          Card(
            child: SwitchListTile(
              contentPadding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),

              title: const Text(
                'Dark Theme',

                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              subtitle: Text(
                darkMode
                    ? 'Dark appearance enabled'
                    : 'Light appearance enabled',
              ),

              secondary: Icon(
                darkMode
                    ? Icons.dark_mode
                    : Icons.light_mode_outlined,

                color: colors.primary,
              ),

              value: darkMode,

              onChanged: (value) {
                ref.read(settingsProvider.notifier)
                    .setDark(value);
              },
            ),
          ),

          const SizedBox(height: 20),

          // ================= PRIVACY INFORMATION =================

          if (user != null) ...[
            const SectionTitle(
              title: 'Privacy & Security',
            ),
 navigationCard(
  context,
  title: 'Security Settings',
  subtitle: 'Fingerprint and biometric authentication',
  icon: Icons.fingerprint,
  onTap: () {
    context.push('/security');
  },
),

const SizedBox(height: 8),
            const AppCard(
              title: 'Payment Account Privacy',

              subtitle:
                  'Receiving account numbers are masked '
                  'on your profile. Never share your wallet '
                  'PIN, password or OTP.',

              icon: Icons.privacy_tip_outlined,
            ),

            const SizedBox(height: 8),

            const AppCard(
              title: 'Development Mode',

              subtitle:
                  'Your profile and payment settings are stored in Firebase. '
                  'Groups, expenses and payment requests are synced. Receipt storage is still local.',

              icon: Icons.info_outline,
            ),

            const SizedBox(height: 24),
          ],

          // ================= LOGOUT / LOGIN =================

          if (user != null)
            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,

                  side: BorderSide(
                    color: colors.error,
                  ),

                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                ),

                onPressed: () {
                  logout(
                    context,
                    ref,
                  );
                },

                icon: const Icon(Icons.logout),

                label: const Text('Logout'),
              ),
            )
          else
            PrimaryButton(
              label: 'Go to Login',

              onPressed: () {
                context.go('/');
              },
            ),

          const SizedBox(height: 24),

          // ================= APP INFORMATION =================

          const Center(
            child: Text(
              'Expense Splitter',

              style: TextStyle(
                fontWeight: FontWeight.bold,

                fontSize: 14,
              ),
            ),
          ),

          const SizedBox(height: 4),

          Center(
            child: Text(
              'Smart Shared Expense Management',

              style: Theme.of(context)
                  .textTheme.bodySmall,
            ),
          ),

          const SizedBox(height: 4),

          const Center(
            child: Text(
              'Version 1.0.0',

              style: TextStyle(
                fontSize: 11,
              ),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
