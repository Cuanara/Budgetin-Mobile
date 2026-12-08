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

  // Fitur lain
  static const String transactions = '/transactions';
}