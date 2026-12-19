import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/providers.dart';

import '../presentation/screens/login_screen.dart';
import '../presentation/screens/signup_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/group_screen.dart';
import '../presentation/screens/create_group_screen.dart';
import '../presentation/screens/add_expense_screen.dart';
import '../presentation/screens/balances_screen.dart';
import '../presentation/screens/profile_screen.dart';
import '../presentation/screens/detail_screen.dart';
import '../presentation/screens/payment_screen.dart';
import '../presentation/screens/payment_approval_screen.dart';
import '../presentation/screens/payment_history_screen.dart';
import '../presentation/screens/payment_settings_screen.dart';
import '../presentation/screens/currency_converter_screen.dart';
import '../presentation/screens/receipt_screen.dart';
import '../presentation/screens/analytics_screen.dart';
import '../presentation/screens/security_screen.dart';

// GPS Location Screen
import '../presentation/screens/location_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
  redirect: (context, state) {
    final signedIn = ref.read(appUserProvider) != null;
    final publicPage = state.matchedLocation == '/' ||
        state.matchedLocation == '/signup';
    if (!signedIn && !publicPage) return '/';
    if (signedIn && publicPage) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (c, s) => const LoginScreen()),

    GoRoute(path: '/signup', builder: (c, s) => const SignupScreen()),

    GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),

    GoRoute(path: '/group', builder: (c, s) => const GroupScreen()),

    GoRoute(
      path: '/group/:id',
      builder: (c, s) =>
          GroupScreen(id: int.tryParse(s.pathParameters['id'] ?? '') ?? -1),
    ),

    GoRoute(path: '/create', builder: (c, s) => const CreateGroupScreen()),

    GoRoute(
      path: '/add',
      builder: (c, s) => AddExpenseScreen(
        groupId: int.tryParse(s.uri.queryParameters['group'] ?? ''),
      ),
    ),

    GoRoute(
      path: '/detail/:id',
      builder: (c, s) =>
          DetailScreen(id: int.tryParse(s.pathParameters['id'] ?? '') ?? -1),
    ),

    GoRoute(
      path: '/edit/:id',
      builder: (c, s) => AddExpenseScreen(
        editId: int.tryParse(s.pathParameters['id'] ?? '') ?? -1,
      ),
    ),

    GoRoute(path: '/balances', builder: (c, s) => const BalancesScreen()),

    GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen()),

    GoRoute(
      path: '/payment/:id',
      builder: (c, s) => PaymentScreen(
        expenseId: int.tryParse(s.pathParameters['id'] ?? '') ?? -1,
      ),
    ),

    GoRoute(
      path: '/payment-approvals',
      builder: (c, s) => const PaymentApprovalScreen(),
    ),

    GoRoute(
      path: '/payment-history',
      builder: (c, s) => const PaymentHistoryScreen(),
    ),

    GoRoute(
      path: '/payment-settings',
      builder: (c, s) => const PaymentSettingsScreen(),
    ),

    GoRoute(
      path: '/currency-converter',
      builder: (c, s) => const CurrencyConverterScreen(),
    ),

    GoRoute(path: '/receipt', builder: (c, s) => const ReceiptScreen()),

    GoRoute(
      path: '/receipt/:id',
      builder: (c, s) => ReceiptScreen(
        expenseId: int.tryParse(s.pathParameters['id'] ?? '') ?? -1,
      ),
    ),

    GoRoute(path: '/analytics', builder: (c, s) => const AnalyticsScreen()),

    // Security Settings
    GoRoute(path: '/security', builder: (c, s) => const SecurityScreen()),

    // GPS Location
    GoRoute(path: '/location', builder: (c, s) => const LocationScreen()),
  ],
);
  ref.listen(appUserProvider.select((user) => user?.uid), (_, _) {
    router.refresh();
  });
  ref.onDispose(router.dispose);
  return router;
});
