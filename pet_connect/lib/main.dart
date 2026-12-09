import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'config/supabase_config.dart';
import 'core/widgets/booking_alerts.dart';
import 'services/onboarding_store.dart';
import 'services/portal_gate.dart';
import 'services/recovery_link.dart';

Future<void> main() async {
  // Clean web URLs: localhost:8080/owner/home instead of localhost:8080/#/owner/home
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Look at a password-reset link before Supabase uses it.
  RecoveryLink.capture(Uri.base);
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  await OnboardingStore.load();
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
      routerConfig: router,
      // Booking pop-ups (new request, confirmed, declined...) over every screen.
      builder: (context, child) => BookingAlerts(child: child ?? const SizedBox.shrink()),
    );
  }
}
