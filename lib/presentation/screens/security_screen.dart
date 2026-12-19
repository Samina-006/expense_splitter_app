
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../data/biometric_service.dart';

import '../widgets/screen_body.dart';
import '../widgets/app_card.dart';
import '../widgets/section_title.dart';
import '../widgets/primary_button.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() =>
      _SecurityScreenState();
}

class _SecurityScreenState
    extends ConsumerState<SecurityScreen> {

  final service = BiometricService();

  BiometricStatus? status;

  String? initialUserEmail;

  String? lastResult;

  DateTime? lastAuthentication;

  bool enabled = false;

  bool loading = true;

  bool authenticating = false;

  bool? lastSuccess;

  String? loadError;

  // ================= INITIALIZATION =================

  @override
  void initState() {
    super.initState();

    initialUserEmail =
        ref.read(appUserProvider)?.email;

    loadSecuritySettings();
  }

  bool sameUser() {
    final user = ref.read(appUserProvider);

    return user != null &&
        user.email == initialUserEmail;
  }

  // ================= MESSAGE =================

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }

  // ================= LOAD SECURITY SETTINGS =================

  Future<void> loadSecuritySettings() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      loadError = null;
    });

    try {
      final result =
          await service.checkStatus();

      final email = initialUserEmail;

      final preference = email != null
          ? await service.isEnabled(email)
          : false;

      if (!mounted) return;

      setState(() {
        status = result;

        enabled = preference;

        loading = false;
      });

    } catch (_) {
      if (!mounted) return;

      setState(() {
        loading = false;

        loadError =
            'Unable to load security settings.';
      });
    }
  }

  // ================= UPDATE BIOMETRIC PREFERENCE =================

  Future<void> changeBiometricSetting(
    bool value,
  ) async {
    if (loading ||
        authenticating ||
        !sameUser()) {
      return;
    }

    final email = initialUserEmail;

    if (email == null) return;

    if (status?.available != true) {
      message(
        status?.message ??
        'Biometric authentication is unavailable',
      );

      return;
    }

    setState(() {
      authenticating = true;
    });

    try {
      final result =
          await service.authenticate(
        reason: value
            ? 'Verify your identity to enable '
              'biometric protection'
            : 'Verify your identity to disable '
              'biometric protection',
      );

      if (!mounted || !sameUser()) return;

      setState(() {
        lastResult = result.message;

        lastSuccess = result.success;

        if (result.success) {
          lastAuthentication =
              DateTime.now();
        }
      });

      if (!result.success) {
        message(result.message);
        return;
      }

      await service.setEnabled(
        email,

        value,
      );

      if (!mounted || !sameUser()) return;

      setState(() {
        enabled = value;
      });

      message(
        value
            ? 'Biometric preference enabled'
            : 'Biometric preference disabled',
      );

    } catch (_) {
      if (!mounted) return;

      message(
        'Unable to update security settings',
      );

    } finally {
      if (mounted) {
        setState(() {
          authenticating = false;
        });
      }
    }
  }

  // ================= TEST AUTHENTICATION =================

  Future<void> testAuthentication() async {
    if (authenticating ||
        loading ||
        !sameUser()) {
      return;
    }

    if (status?.available != true) {
      message(
        status?.message ??
        'Biometric authentication unavailable',
      );

      return;
    }

    setState(() {
      authenticating = true;
    });

    try {
      final result =
          await service.authenticate(
        reason:
            'Authenticate to test biometric security',
      );

      if (!mounted || !sameUser()) return;

      setState(() {
        lastResult = result.message;

        lastSuccess = result.success;

        if (result.success) {
          lastAuthentication =
              DateTime.now();
        }
      });

      await showDialog<void>(
        context: context,

        builder: (dialogContext) =>
            AlertDialog(
          title: Column(
            children: [
              Icon(
                result.success
                    ? Icons.verified_user_outlined
                    : Icons.error_outline,

                size: 64,

                color: result.success
                    ? const Color(0xFF16A34A)
                    : Theme.of(dialogContext)
                        .colorScheme.error,
              ),

              const SizedBox(height: 12),

              Text(
                result.success
                    ? 'Authentication Successful'
                    : 'Authentication Unsuccessful',

                textAlign: TextAlign.center,
              ),
            ],
          ),

          content: Text(
            result.message,

            textAlign: TextAlign.center,
          ),

          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },

              child: const Text('Done'),
            ),
          ],
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          authenticating = false;
        });
      }
    }
  }

  // ================= DATE FORMAT =================

  String formatDate(DateTime date) {
    final day =
        date.day.toString().padLeft(2, '0');

    final month =
        date.month.toString().padLeft(2, '0');

    final hour =
        date.hour.toString().padLeft(2, '0');

    final minute =
        date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} '
        'at $hour:$minute';
  }

  // ================= SECURITY HEADER =================

  Widget overviewCard() {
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

        borderRadius:
            BorderRadius.circular(24),
      ),

      child: Column(
        children: [
          const CircleAvatar(
            radius: 45,

            backgroundColor: Colors.white24,

            child: Icon(
              Icons.fingerprint,

              size: 58,

              color: Colors.white,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Security & Privacy',

            style: TextStyle(
              color: Colors.white,

              fontSize: 24,

              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Manage biometric authentication '
            'and device security preferences.',

            textAlign: TextAlign.center,

            style: TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 16,

              vertical: 8,
            ),

            decoration: BoxDecoration(
              color: Colors.white24,

              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: Text(
              loading
                  ? 'Checking device...'
                  : status?.available == true
                      ? 'Biometrics Available'
                      : 'Biometrics Unavailable',

              style: const TextStyle(
                color: Colors.white,

                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= DEVICE STATUS CARD =================

  Widget deviceStatusCard() {
    final currentStatus = status;

    if (currentStatus == null) {
      return const SizedBox.shrink();
    }

    final colors =
        Theme.of(context).colorScheme;

    final available =
        currentStatus.available;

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
                  backgroundColor: available
                      ? Colors.green.withValues(
                          alpha: 0.12,
                        )
                      : colors
                          .surfaceContainerHighest,

                  child: Icon(
                    available
                        ? Icons.check_circle_outline
                        : Icons.info_outline,

                    color: available
                        ? const Color(0xFF16A34A)
                        : colors.outline,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    available
                        ? 'Compatible Device'
                        : 'Biometrics Unavailable',

                    style: const TextStyle(
                      fontWeight:
                          FontWeight.bold,

                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(currentStatus.message),

            const Divider(height: 28),

            ListTile(
              contentPadding: EdgeInsets.zero,

              leading: const Icon(
                Icons.devices_outlined,
              ),

              title: const Text(
                'Current Platform',
              ),

              subtitle: Text(
                kIsWeb
                    ? 'Web Browser'
                    : defaultTargetPlatform.name,
              ),
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,

              leading: const Icon(
                Icons.fingerprint,
              ),

              title: const Text(
                'Biometric Hardware',
              ),

              subtitle: Text(
                currentStatus.supported
                    ? 'Supported'
                    : 'Unavailable',
              ),
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,

              leading: const Icon(
                Icons.person_search_outlined,
              ),

              title: const Text(
                'Enrolled Biometrics',
              ),

              subtitle: Text(
                available
                    ? '${currentStatus.biometrics.length} '
                      'available type(s)'
                    : 'None available',
              ),
            ),

            if (available) ...[
              const Divider(),

              Wrap(
                spacing: 8,

                runSpacing: 8,

                children: [
                  for (final biometric
                      in currentStatus.biometrics)
                    Chip(
                      avatar: const Icon(
                        Icons.verified_user_outlined,

                        size: 17,
                      ),

                      label: Text(
                        service.biometricName(
                          biometric,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= BIOMETRIC SETTINGS CARD =================

  Widget biometricSettingsCard() {
    final available =
        status?.available == true;

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            contentPadding:
                const EdgeInsets.all(16),

            secondary: const Icon(
              Icons.fingerprint,

              size: 30,
            ),

            title: const Text(
              'Biometric App Lock',

              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            subtitle: Text(
              !available
                  ? 'Requires a compatible device'
                  : enabled
                      ? 'Biometric preference enabled'
                      : 'Enable biometric preference',
            ),

            value: enabled,

            onChanged:
                available &&
                !authenticating &&
                !loading &&
                loadError == null
                    ? changeBiometricSetting
                    : null,
          ),

          const Divider(),

          ListTile(
            leading: const Icon(
              Icons.security_outlined,
            ),

            title: const Text(
              'App Lock Integration',
            ),

            subtitle: const Text(
              'Preference storage is ready. '
              'Application-wide lock enforcement '
              'will be connected during '
              'authentication integration.',
            ),
          ),

          const Divider(),

          Padding(
            padding: const EdgeInsets.all(16),

            child: SizedBox(
              width: double.infinity,

              child: FilledButton.icon(
                onPressed:
                    available &&
                    !authenticating &&
                    !loading
                        ? testAuthentication
                        : null,

                icon: authenticating
                    ? const SizedBox(
                        width: 20,

                        height: 20,

                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.fingerprint,
                      ),

                label: Text(
                  authenticating
                      ? 'Authenticating...'
                      : 'Test Biometric Authentication',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= LAST AUTHENTICATION RESULT =================

  Widget authenticationResultCard() {
    if (lastResult == null) {
      return const AppCard(
        title: 'No Authentication Tests',

        subtitle:
            'Your latest biometric authentication '
            'result will appear here.',

        icon: Icons.history,
      );
    }

    final colors =
        Theme.of(context).colorScheme;

    final success =
        lastSuccess == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Icon(
                  success
                      ? Icons.check_circle
                      : Icons.error_outline,

                  color: success
                      ? const Color(0xFF16A34A)
                      : colors.error,

                  size: 30,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    success
                        ? 'Authentication Successful'
                        : 'Authentication Unsuccessful',

                    style: const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Text(lastResult!),

            if (lastAuthentication != null) ...[
              const SizedBox(height: 12),

              Text(
                'Last successful verification: '
                '${formatDate(lastAuthentication!)}',

                style: Theme.of(context)
                    .textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= PRIVACY INFORMATION =================

  Widget privacyInformation() {
    return const Column(
      children: [
        AppCard(
          title: 'Your Biometrics Stay Private',

          subtitle:
              'Fingerprint and facial information '
              'are managed by your operating system. '
              'Expense Splitter does not store '
              'biometric images.',

          icon: Icons.privacy_tip_outlined,
        ),

        SizedBox(height: 10),

        AppCard(
          title: 'Account Authentication',

          subtitle:
              'Biometric verification is an additional '
              'device security feature. It does not '
              'replace your account password '
              'or Firebase authentication.',

          icon: Icons.lock_outline,
        ),

        SizedBox(height: 10),

        AppCard(
          title: 'Payment Security',

          subtitle:
              'Biometric verification does not confirm '
              'that an external payment was transferred '
              'or received.',

          icon: Icons.verified_user_outlined,
        ),
      ],
    );
  }

  // ================= WEB PLATFORM NOTICE =================

  Widget browserNotice() {
    final colors =
        Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: colors.tertiaryContainer,

        borderRadius:
            BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.computer_outlined,

                color:
                    colors.onTertiaryContainer,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Browser Environment',

                  style: TextStyle(
                    fontWeight:
                        FontWeight.bold,

                    color:
                        colors.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            'You are running Expense Splitter '
            'in a web browser. The local_auth '
            'package does not provide biometric '
            'authentication for Flutter Web.\n\n'
            'You can view security settings here, '
            'but actual fingerprint verification '
            'requires a supported native device.',

            style: TextStyle(
              color:
                  colors.onTertiaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  // ================= MAIN SCREEN =================

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);

    if (user == null ||
        user.email != initialUserEmail) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Security Settings',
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
                'Please log in to manage security.',
              ),
            ),

            PrimaryButton(
              label: 'Go to Login',

              onPressed: () {
                context.go('/');
              },
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Security Settings',
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh device status',

            onPressed:
                loading || authenticating
                    ? null
                    : loadSecuritySettings,

            icon: const Icon(
              Icons.refresh,
            ),
          ),
        ],
      ),

      body: ScreenBody(
        children: [
          overviewCard(),

          const SizedBox(height: 20),

          // ================= BROWSER NOTICE =================

          if (kIsWeb) ...[
            browserNotice(),

            const SizedBox(height: 20),
          ],

          // ================= DEVICE STATUS =================

          const SectionTitle(
            title: 'Device Compatibility',
          ),

          if (loading)
            const Padding(
              padding: EdgeInsets.all(30),

              child: Center(
                child:
                    CircularProgressIndicator(),
              ),
            )

          else if (loadError != null)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.error_outline,
                ),

                title: Text(loadError!),

                trailing: IconButton(
                  tooltip: 'Retry',

                  icon: const Icon(Icons.refresh),

                  onPressed:
                      loadSecuritySettings,
                ),
              ),
            )

          else
            deviceStatusCard(),

          const SizedBox(height: 20),

          // ================= BIOMETRIC SETTINGS =================

          const SectionTitle(
            title: 'Biometric Authentication',
          ),

          biometricSettingsCard(),

          const SizedBox(height: 20),

          // ================= AUTHENTICATION HISTORY =================

          const SectionTitle(
            title: 'Last Authentication',
          ),

          authenticationResultCard(),

          const SizedBox(height: 20),

          // ================= ACCOUNT SECURITY =================

          const SectionTitle(
            title: 'Account Security',
          ),

          AppCard(
            title: user.name,

            subtitle: user.email,

            icon: Icons.person_outline,
          ),

          const SizedBox(height: 12),

          const AppCard(
            title: 'Password Protection',

            subtitle:
                'Your email and password are authenticated by Firebase. '
                'Never share your password or OTP.',

            icon: Icons.password_outlined,
          ),

          const SizedBox(height: 20),

          // ================= PRIVACY INFORMATION =================

          const SectionTitle(
            title: 'Privacy Information',
          ),

          privacyInformation(),

          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/profile');
              }
            },

            icon: const Icon(
              Icons.arrow_back,
            ),

            label: const Text(
              'Back to Profile',
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
