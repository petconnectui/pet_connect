import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_shell.dart';
import '../core/widgets/responsive.dart';
import '../services/onboarding_store.dart';
import '../services/portal_gate.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/admin_login_screen.dart';
import '../features/admin/providers_management_screen.dart';
import '../features/admin/reports_settings_screen.dart';
import '../features/admin/users_screen.dart';
import '../features/admin/verify_provider_screen.dart';
import '../features/auth/forgot_email_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/auth/role_selection_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/chat/messages_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/owner/book_service_screen.dart';
import '../features/owner/booking_success_screen.dart';
import '../features/owner/choose_service_screen.dart';
import '../features/owner/confirm_booking_screen.dart';
import '../features/owner/filters_screen.dart';
import '../features/owner/find_providers_screen.dart';
import '../features/owner/my_bookings_screen.dart';
import '../features/owner/my_pets_screen.dart';
import '../features/owner/nearby_map_screen.dart';
import '../features/owner/owner_home_screen.dart';
import '../features/owner/owner_profile_screen.dart';
import '../features/owner/provider_profile_screen.dart';
import '../features/owner/search_screen.dart';
import '../features/provider/booking_requests_screen.dart';
import '../features/provider/customers_screen.dart';
import '../features/provider/manage_services_screen.dart';
import '../features/provider/provider_dashboard_screen.dart';
import '../features/provider/provider_own_profile_screen.dart';
import '../features/provider/provider_registration_screen.dart';
import '../features/provider/qr_scan_screen.dart';
import '../features/provider/schedule_screen.dart';
import '../models/app_user.dart';
import '../services/providers.dart';
import 'routes.dart';

/// Decides where each user may go:
/// signed out -> welcome/login/register/admin login only
/// signed in, no role -> role selection
/// owner -> /owner/..., provider -> /provider/..., admin -> /admin/...
class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this._ref) {
    _ref.listen<AsyncValue<AppUser?>>(appUserProvider, (_, __) => notifyListeners());
    _recoverySub = _ref.read(authServiceProvider).onPasswordRecovery.listen((_) {
      recovering = true;
      notifyListeners();
    });
  }

  final Ref _ref;
  late final StreamSubscription<void> _recoverySub;

  /// True after a password-reset link was opened, until a new password is saved.
  bool recovering = false;

  void finishRecovery() {
    recovering = false;
    notifyListeners();
  }

  /// Re-run the redirect rules (after a login role check finishes).
  void refresh() => notifyListeners();

  @override
  void dispose() {
    _recoverySub.cancel();
    super.dispose();
  }

  static const _publicPaths = {
    Routes.onboarding,
    Routes.welcome,
    Routes.login,
    Routes.register,
    Routes.forgotPassword,
    Routes.forgotEmail,
    Routes.adminLogin,
  };

  String? redirect(BuildContext context, GoRouterState state) {
    final userAsync = _ref.read(appUserProvider);
    final loc = state.matchedLocation;

    // Opened a password-reset email link: show the new-password screen first.
    // The reset screen itself handles "still loading" and "link expired".
    if (loc == Routes.resetPassword) return null;
    if (recovering) return Routes.resetPassword;

    // Password accepted, role still being checked by the database: stay put,
    // so a wrong-role account never flashes the other dashboard.
    if (PortalGate.checking) return null;

    // Still checking login -> splash.
    if (!userAsync.hasValue && !userAsync.hasError) {
      return loc == Routes.splash ? null : Routes.splash;
    }

    final user = userAsync.valueOrNull;
    if (user == null) {
      if (_publicPaths.contains(loc)) return null;
      // First time on this device: show the onboarding slides, then Log in / Create account.
      return OnboardingStore.done ? Routes.welcome : Routes.onboarding;
    }

    // Came back from Google: the Login screen checks the role for the tab used.
    if (PortalGate.pendingGoogle != null) return loc == Routes.login ? null : Routes.login;

    if (user.role == null) return loc == Routes.role ? null : Routes.role;

    final home = switch (user.role!) {
      UserRole.owner => Routes.ownerHome,
      UserRole.provider => Routes.providerDashboard,
      UserRole.admin => Routes.adminDashboard,
    };

    if (_publicPaths.contains(loc) || loc == Routes.splash || loc == Routes.role) {
      return home;
    }

    if (loc == Routes.notifications) return null;

    // Keep each role inside its own app.
    final allowed = switch (user.role!) {
      UserRole.owner => loc.startsWith('/owner') || loc.startsWith('/chat'),
      UserRole.provider => loc.startsWith('/provider') || loc.startsWith('/chat'),
      UserRole.admin => loc.startsWith('/admin'),
    };
    return allowed ? null : home;
  }
}

/// Exposed so the reset screen can end recovery mode.
final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  final notifier = RouterNotifier(ref);
  ref.onDispose(notifier.dispose);
  return notifier;
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  // Pages outside the tab shells. On tablets/desktops they are kept at a
  // readable width; sign-in pages get the brand panel on desktops.
  const authPaths = {
    Routes.splash,
    Routes.onboarding,
    Routes.welcome,
    Routes.login,
    Routes.register,
    Routes.role,
    Routes.resetPassword,
    Routes.forgotEmail,
    Routes.forgotPassword,
    Routes.adminLogin,
  };
  GoRoute page(String path, Widget Function(GoRouterState s) build) => GoRoute(
        path: path,
        builder: (context, state) {
          final child = build(state);
          if (authPaths.contains(path)) return AuthFrame(child: child);
          if (path == Routes.nearbyMap) return child;
          return ResponsiveFrame(maxWidth: path.startsWith('/chat') ? 900 : 760, child: child);
        },
      );

  StatefulShellBranch tab(String path, Widget child) =>
      StatefulShellBranch(routes: [GoRoute(path: path, builder: (_, __) => child)]);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      // Shared start
      page(Routes.splash, (_) => const SplashScreen()),
      page(Routes.onboarding, (_) => const OnboardingScreen()),
      page(Routes.welcome, (_) => const WelcomeScreen()),
      page(Routes.login, (_) => const LoginScreen()),
      page(Routes.register, (s) => RegisterScreen(portal: s.extra is LoginPortal ? s.extra as LoginPortal : null)),
      page(Routes.role, (_) => const RoleSelectionScreen()),
      page(Routes.resetPassword, (_) => const ResetPasswordScreen()),
      page(Routes.forgotEmail, (_) => const ForgotEmailScreen()),
      page(Routes.forgotPassword, (s) => ForgotPasswordScreen(email: s.extra is String ? s.extra as String : '')),

      // Owner app
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, items: ownerTabs, area: 'Pet owner'),
        branches: [
          tab(Routes.ownerHome, const OwnerHomeScreen()),
          tab(Routes.ownerExplore, const FindProvidersScreen()),
          tab(Routes.ownerBookings, const MyBookingsScreen()),
          tab(Routes.ownerProfile, const OwnerProfileScreen()),
        ],
      ),
      page('/owner/provider/:id', (s) => ProviderProfileScreen(id: s.pathParameters['id'])),
      page(Routes.filters, (_) => const FiltersScreen()),
      page(Routes.nearbyMap, (_) => const NearbyMapScreen()),
      page('/owner/book/:id/service', (s) => ChooseServiceScreen(id: s.pathParameters['id'])),
      page('/owner/book/:id/schedule', (s) => BookServiceScreen(id: s.pathParameters['id'])),
      page(Routes.confirmBooking, (_) => const ConfirmBookingScreen()),
      page(Routes.bookingSuccess, (_) => const BookingSuccessScreen()),
      page(Routes.myPets, (_) => const MyPetsScreen()),
      page(Routes.ownerSearch, (_) => const SearchScreen()),

      // Provider app
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, items: providerTabs, area: 'Service provider'),
        branches: [
          tab(Routes.providerDashboard, const ProviderDashboardScreen()),
          tab(Routes.providerBookings, const BookingRequestsScreen()),
          tab(Routes.providerMessages, const MessagesScreen()),
          tab(Routes.providerProfileOwn, const ProviderOwnProfileScreen()),
        ],
      ),
      page(Routes.providerRegister, (_) => const ProviderRegistrationScreen()),
      page(Routes.manageServices, (_) => const ManageServicesScreen()),
      page(Routes.schedule, (_) => const ScheduleScreen()),
      page(Routes.qrScan, (_) => const QrScanScreen()),
      page(Routes.customers, (_) => const CustomersScreen()),

      // Chat (owner and provider)
      page('/chat/:id', (s) => ChatScreen(id: s.pathParameters['id'])),

      // Admin console
      page(Routes.adminLogin, (_) => const AdminLoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, items: adminTabs, area: 'Admin console'),
        branches: [
          tab(Routes.adminDashboard, const AdminDashboardScreen()),
          tab(Routes.adminUsers, const UsersScreen()),
          tab(Routes.adminProviders, const ProvidersManagementScreen()),
          tab(Routes.adminSettings, const ReportsSettingsScreen()),
        ],
      ),
      page('/admin/verify/:id', (s) => VerifyProviderScreen(id: s.pathParameters['id'])),

      page(Routes.notifications, (_) => const NotificationsScreen()),
    ],
  );
});
