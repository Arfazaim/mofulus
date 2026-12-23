import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_session_notifier.dart';
import 'features/scanner/application/pending_share_notifier.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MoFulusApp()));
}

class MoFulusApp extends ConsumerWidget {
  const MoFulusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    ref.listen(pendingShareProvider, (_, payload) {
      if (payload != null) {
        final session = ref.read(authSessionProvider);
        if (session.isAuthenticated) {
          router.push('/scan/processing');
        }
      }
    });

    ref.listen(authSessionProvider, (prev, session) {
      if ((prev?.isAuthenticated != true) && session.isAuthenticated) {
        final payload = ref.read(pendingShareProvider);
        if (payload != null) {
          Future.microtask(() => router.push('/scan/processing'));
        }
      }
    });

    return MaterialApp.router(
      title: 'MoFulus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(context),
      darkTheme: AppTheme.darkTheme(context),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
