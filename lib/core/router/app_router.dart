import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/accounts/application/accounts_notifier.dart';
import '../../features/accounts/data/account_models.dart';
import '../../features/accounts/presentation/onboarding_account_screen.dart';
import '../../features/auth/application/auth_session_notifier.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/home_shell.dart';
import '../../features/transactions/data/transaction_models.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/transactions/presentation/transaction_form_screen.dart';
import '../../features/scanner/presentation/scan_processing_screen.dart';
import '../../features/scanner/presentation/draft_confirm_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthSessionState>(
      authSessionProvider,
      (_, _) => notifyListeners(),
    );
    ref.listen<AsyncValue<List<AccountModel>>>(
      accountsProvider,
      (_, _) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final session = ref.read(authSessionProvider);
      final loc = state.matchedLocation;

      if (session.status == AuthStatus.checking ||
          session.status == AuthStatus.networkError) {
        return loc == '/splash' ? null : '/splash';
      }

      if (session.status == AuthStatus.unauthenticated) {
        if (loc == '/login' || loc == '/register') return null;
        return '/login';
      }

      if (session.isAuthenticated) {
        final accountsAsync = ref.read(accountsProvider);
        if (accountsAsync.isLoading && !accountsAsync.hasValue) {
          return loc == '/splash' ? null : '/splash';
        }

        final accounts = accountsAsync.value;
        if (accounts != null && accounts.isEmpty) {
          return loc == '/onboarding/account' ? null : '/onboarding/account';
        }

        if (loc == '/splash' ||
            loc == '/login' ||
            loc == '/register' ||
            loc == '/onboarding/account') {
          return '/home';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding/account',
        builder: (_, _) => const OnboardingAccountScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const HomeShell(),
      ),
      GoRoute(
        path: '/transactions/new',
        builder: (_, _) => const TransactionFormScreen(),
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (_, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id']!,
          initialTransaction: state.extra as TransactionModel?,
        ),
      ),
      GoRoute(
        path: '/scan/processing',
        builder: (_, _) => const ScanProcessingScreen(),
      ),
      GoRoute(
        path: '/scan/confirm',
        builder: (_, state) => DraftConfirmScreen(
          args: state.extra as DraftConfirmArgs,
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (_, _) => const ReportsScreen(),
      ),
    ],
  );
});
