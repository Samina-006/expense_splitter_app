
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../widgets/screen_body.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_title.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() =>
      _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final form = GlobalKey<FormState>();

  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool hidePassword = true;
  bool hideConfirm = true;

  bool submitting = false;

  Future<void> signup() async {
    if (submitting) return;
    if (!form.currentState!.validate()) return;

    setState(() => submitting = true);
    final error = await ref.read(appUserProvider.notifier).signup(
      name.text,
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
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Up'),
      ),

      body: Form(
        key: form,
        child: ScreenBody(
          children: [
            const Center(
              child: CircleAvatar(
                radius: 45,
                child: Icon(
                  Icons.person_add_alt_1,
                  size: 42,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Create Account',
                style: Theme.of(context)
                    .textTheme.headlineSmall,
              ),
            ),

            const Center(
              child: Text(
                'Start sharing expenses with friends.',
              ),
            ),

            const SectionTitle(title: 'Personal Information'),

            TextFormField(
              controller: name,
              maxLength: 200,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty
                      ? 'Enter your name'
                      : null,
            ),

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

            TextFormField(
              controller: confirmPassword,
              obscureText: hideConfirm,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    hideConfirm
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      hideConfirm = !hideConfirm;
                    });
                  },
                ),
              ),
              validator: (v) =>
                  v != password.text
                      ? 'Passwords do not match'
                      : null,
            ),

            const SizedBox(height: 8),

            PrimaryButton(
              label: submitting ? 'Please wait...' : 'Create Account',
              onPressed: submitting ? null : signup,
            ),

            TextButton(
              onPressed: submitting ? null : () => context.go('/'),
              child: const Text(
                'Already have an account? Login',
              ),
            ),


          ],
        ),
      ),
    );
  }
}
