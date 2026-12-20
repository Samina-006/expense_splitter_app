import 'injection_container.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'app/theme.dart';
import 'app/router.dart';
import 'data/providers.dart';
import 'app/biometric_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
await Hive.initFlutter();
await Hive.openBox<String>('currency_rates');
configureDependencies();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final container = ProviderContainer();
  final error = await container.read(appUserProvider.notifier).restoreSession();
  container.read(startupMessageProvider.notifier).setMessage(error);
  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Expense Splitter',
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: ref.watch(settingsProvider) ? ThemeMode.dark : ThemeMode.light,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => BiometricGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
