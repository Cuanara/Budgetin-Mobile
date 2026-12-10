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

  // Transaction
  static const String transactions = '/transactions';

  // Dashboard
  static const String dashboard = '/dashboard';
  static const String annualExpenses = '/dashboard/annual-expenses';

  // Wishlist
  // Wishlist
  static const String wishlists = '/wishlists';

  static String wishlistById(String id) =>
      '$wishlists/${Uri.encodeComponent(id)}';

  static String archiveWishlist(String id) => '${wishlistById(id)}/archive';

  static String unarchiveWishlist(String id) => '${wishlistById(id)}/unarchive';

  static String confirmWishlistPurchase(String id) =>
      '${wishlistById(id)}/confirm-purchase';
}
