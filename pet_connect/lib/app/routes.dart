/// Every route path in one place. Use these instead of typing strings.
class Routes {
  Routes._();

  // Shared start
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const role = '/role';
  static const resetPassword = '/reset-password';
  static const forgotPassword = '/forgot-password';
  static const forgotEmail = '/forgot-email';

  // Owner app - tabs
  static const ownerHome = '/owner/home';
  static const ownerExplore = '/owner/explore';
  static const ownerBookings = '/owner/bookings';
  static const ownerProfile = '/owner/profile';
  // Owner app - pushed screens
  static String providerProfile(String id) => '/owner/provider/$id';
  static const filters = '/owner/filters';
  static const nearbyMap = '/owner/map';

  /// The map, starting on one provider.
  static String mapOf(String providerId) => '$nearbyMap?provider=$providerId';
  static String chooseService(String providerId) => '/owner/book/$providerId/service';
  static String bookService(String providerId) => '/owner/book/$providerId/schedule';
  static const confirmBooking = '/owner/book/confirm';
  static const bookingSuccess = '/owner/book/success';
  static const myPets = '/owner/pets';
  static const ownerSearch = '/owner/search';
  static const visitRecord = '/owner/record';

  // Provider app - tabs
  static const providerDashboard = '/provider/dashboard';
  static const providerBookings = '/provider/bookings';
  static const providerMoney = '/provider/money';
  static const providerProfileOwn = '/provider/profile';
  // Provider app - pushed screens
  static const providerRegister = '/provider/register';
  static const manageServices = '/provider/services';
  static const schedule = '/provider/schedule';
  static const qrScan = '/provider/scan';
  static const customers = '/provider/customers';
  static const providerMessages = '/provider/messages';

  // Shared chat
  static String chat(String chatId) => '/chat/$chatId';

  // Admin console
  static const adminLogin = '/admin/login';
  static const adminDashboard = '/admin/dashboard';
  static const adminUsers = '/admin/users';
  static const adminProviders = '/admin/providers';
  static const adminSettings = '/admin/settings';
  static String verifyProvider(String id) => '/admin/verify/$id';

  // All roles
  static const notifications = '/notifications';
  static const privacy = '/privacy';
  static const terms = '/terms';

  /// Bottom-nav tab paths: open these with context.go, everything else with context.push.
  static const tabPaths = {
    ownerHome,
    ownerExplore,
    ownerBookings,
    ownerProfile,
    providerDashboard,
    providerBookings,
    providerMoney,
    providerProfileOwn,
    adminDashboard,
    adminUsers,
    adminProviders,
    adminSettings,
  };
}
