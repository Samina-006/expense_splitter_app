import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BottomNav extends StatelessWidget {
  final int index;

  const BottomNav({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) {
        if (i == 0) context.go('/home');
        if (i == 1) context.go('/group');
        if (i == 2) context.go('/balances');
        if (i == 3) context.go('/profile');
      },
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Groups'),
        NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Balances'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
      ],
    );
  }
}
