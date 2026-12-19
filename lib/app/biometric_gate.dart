import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/biometric_service.dart';
import '../data/providers.dart';

class BiometricGate extends ConsumerStatefulWidget {
  const BiometricGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends ConsumerState<BiometricGate>
    with WidgetsBindingObserver {
  final BiometricService _service = BiometricService();
  bool _locked = false;
  bool _checking = true;
  bool _authenticating = false;
  String? _email;
  String? _message;
  bool _promptScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncUser());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _syncUser() async {
    final user = ref.read(appUserProvider);
    final email = user?.email;
    if (email == null) {
      if (_email != null) await _service.clearPreference(_email!);
      if (!mounted) return;
      setState(() {
        _email = null;
        _locked = false;
        _checking = false;
        _message = null;
      });
      return;
    }

    final changed = _email != email;
    _email = email;
    final enabled = await _service.isEnabled(email);
    if (!mounted) return;
    if (changed && enabled) {
      setState(() {
        _locked = true;
        _checking = false;
        _message = 'Unlock with your fingerprint or face to continue.';
      });
      _schedulePrompt();
    } else {
      setState(() {
        _checking = false;
        if (!enabled) _locked = false;
      });
    }
  }

  void _schedulePrompt() {
    if (_promptScheduled) return;
    _promptScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _promptScheduled = false;
      if (mounted && _locked) await _unlock();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final email = _email;
      if (email != null) {
        _service.isEnabled(email).then((enabled) {
          if (mounted && enabled) setState(() => _locked = true);
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      // Keep the app locked after backgrounding. The user explicitly taps
      // Unlock app, avoiding repeated system prompts on resume.
      _syncUser();
    }
  }

  Future<void> _unlock() async {
    final email = _email;
    if (email == null || _authenticating) return;
    setState(() {
      _authenticating = true;
      _message = 'Waiting for biometric verification...';
    });
    final result = await _service.authenticate(
      reason: 'Unlock Expense Splitter',
    );
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      _locked = !result.success;
      _message = result.success
          ? null
          : '${result.message} You can retry or sign out.';
    });
  }

  Future<void> _signOut() async {
    final error = await ref.read(appUserProvider.notifier).logout();
    if (!mounted) return;
    if (error != null) {
      setState(() => _message = '$error The app will remain locked.');
      return;
    }
    setState(() {
      _email = null;
      _locked = false;
      _message = null;
    });
    GoRouter.of(context).go('/');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    if (user?.email != _email && !_checking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncUser();
      });
    }

    if (user == null) return widget.child;
    if (!_locked && !_checking) return widget.child;

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        const ModalBarrier(dismissible: false, color: Color(0xF20B1726)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fingerprint, size: 76, color: Colors.white),
                    const SizedBox(height: 20),
                    const Text(
                      'Expense Splitter is locked',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _checking
                          ? 'Checking your security settings...'
                          : (_message ?? 'Verify your identity to continue.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _authenticating || _checking ? null : _unlock,
                        icon: _authenticating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.lock_open),
                        label: Text(
                          _checking
                              ? 'Checking...'
                              : (_authenticating ? 'Verifying...' : 'Unlock app'),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _authenticating ? null : _signOut,
                      child: const Text(
                        'Sign out',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
