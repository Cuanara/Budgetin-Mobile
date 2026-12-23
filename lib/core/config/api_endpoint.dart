class ApiEndpoint {
  ApiEndpoint._();

  // Auth
  static const String login = '/login';
  static const String googleLogin = '/login-google';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String resendOtp = '/resend-otp';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String logout = '/logout';
  static const String me = '/me';
  static const String changePassword = '/change-password';
  static const String tokenDevice = '/users/token-device';

  // User Profile
  static const String userAvatar = '/users/avatar';

  // Settings
  static const String settings = '/api/settings';

  static String settingById(String id) =>
      '$settings/${Uri.encodeComponent(id)}';

  // Transaction
  static const String transactions = '/transactions';

  // Dashboard
  static const String dashboard = '/dashboard';
  static const String annualExpenses = '/dashboard/annual-expenses';

  // Wallet
  static const String wallets = '/wallets';

  // Category
  static const String categories = '/categories';

  // Wishlist
  static const String wishlists = '/wishlists';

  static String wishlistById(String id) =>
      '$wishlists/${Uri.encodeComponent(id)}';

  static String archiveWishlist(String id) => '${wishlistById(id)}/archive';

  static String unarchiveWishlist(String id) => '${wishlistById(id)}/unarchive';

  static String confirmWishlistPurchase(String id) =>
      '${wishlistById(id)}/confirm-purchase';
      
  static String moveWishlistToSavings(String id) =>
    '${wishlistById(id)}/move-to-savings';

  // Budget
  static const String budgets = '/budgets';
  static const String budgetAllocations = '/budgets/allocations';

  static String budgetAllocationById(String id) =>
      '$budgetAllocations/${Uri.encodeComponent(id)}';

  // Savings
  static const String savingsGoals = '/savings-goals';

  static String savingsGoalDeposits(String savingsGoalId) =>
      '$savingsGoals/${Uri.encodeComponent(savingsGoalId)}/deposits';

  // Financial Reports
  static const financialReportExport = '/financial-reports/export';

  // Notification
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';

  static String notificationById(String id) =>
      '$notifications/${Uri.encodeComponent(id)}';

  static String markNotificationRead(String id) =>
      '${notificationById(id)}/read';
      
}
