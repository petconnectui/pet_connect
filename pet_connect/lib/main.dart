import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'config/supabase_config.dart';
import 'core/widgets/motion.dart';
import 'core/widgets/notification_popups.dart';
import 'core/widgets/reminder_sync.dart';
import 'services/portal_gate.dart';
import 'services/recovery_link.dart';

Future<void> main() async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Look at a password-reset link before Supabase uses it.
  RecoveryLink.capture(Uri.base);
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  await PortalGate.load();
  runApp(const ProviderScope(child: PetConnectApp()));
}

class PetConnectApp extends ConsumerWidget {
  const PetConnectApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'PetConnect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: router,
      builder: (context, child) => ReminderSync(child: NotificationPopups(child: child ?? const SizedBox.shrink())),
    );
  }
}
