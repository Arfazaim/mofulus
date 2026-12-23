import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../accounts/presentation/accounts_screen.dart';
import '../../categories/presentation/categories_screen.dart';
import '../../transactions/presentation/transactions_screen.dart';
import 'dashboard_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _selectTab(int idx) => setState(() => _index = idx);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(
            onOpenHistory: () => _selectTab(1),
            onOpenAccounts: () => _selectTab(2),
          ),
          const TransactionsScreen(),
          const AccountsScreen(),
          const CategoriesScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.house),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.receipt),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.wallet),
            label: 'Akun',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.sparkles),
            label: 'Kategori',
          ),
        ],
      ),
    );
  }
}
