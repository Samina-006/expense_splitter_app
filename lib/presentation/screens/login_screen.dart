
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../widgets/screen_body.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  bool hidePassword = true;

  bool submitting = false;

  Future<void> login() async {
    if (submitting) return;
    if (!form.currentState!.validate()) return;

    setState(() => submitting = true);
    ref.read(startupMessageProvider.notifier).setMessage(null);
    final error = await ref.read(appUserProvider.notifier).login(
      email.text,
      password.text,
    );

    if (!mounted) return;
    setState(() => submitting = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    } else {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startupMessage = ref.watch(startupMessageProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Splitter'),
      ),
      body: Form(
        key: form,
        child: ScreenBody(
          children: [
            const Center(
              child: CircleAvatar(
                radius: 45,
                child: Icon(
                  Icons.account_balance_wallet,
                  size: 45,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Welcome Back!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),

            const Center(
              child: Text('Split expenses. Simplify payments.'),
            ),

            if (startupMessage != null) Text(startupMessage),
            const SectionTitle(title: 'Login'),

            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) =>
                  v == null ||
                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(v.trim())
                      ? 'Enter a valid email'
                      : null,
            ),

            TextFormField(
              controller: password,
              obscureText: hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                ),
              ),
              validator: (v) =>
                  (v ?? '').length < 6
                      ? 'Use at least 6 characters'
                      : null,
            ),

            PrimaryButton(
              label: submitting ? 'Please wait...' : 'Login',
              onPressed: submitting ? null : login,
            ),

            TextButton(
              onPressed: submitting ? null : () => context.push('/signup'),
              child: const Text(
                'New user? Create an account',
              ),
            ),


          ],
        ),
      ),
    );
  }
}
