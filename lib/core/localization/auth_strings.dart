/// Centralized authentication UI strings prepared for future ARB localization.
abstract final class AuthStrings {
  static const String welcomeHeadline = 'Smart Farming Starts Here';
  static const String welcomeSubtitle =
      'Connect your farms, crops, and agricultural decisions in one offline-ready ecosystem.';
  static const String signIn = 'Sign In';
  static const String createAccount = 'Create Account';
  static const String signOut = 'Sign Out';
  static const String emailLabel = 'Email Address';
  static const String emailHint = 'you@example.com';
  static const String passwordLabel = 'Password';
  static const String confirmPasswordLabel = 'Confirm Password';
  static const String fullNameLabel = 'Full Name';
  static const String phoneOptionalLabel = 'Phone Number (Optional)';
  static const String phoneHelperText = 'No SMS OTP verification required.';
  static const String primaryRoleLabel = 'Primary Role';
  static const String forgotPassword = 'Forgot Password?';
  static const String sendResetLink = 'Send Reset Link';
  static const String resetPasswordSent =
      'If an account exists for that email, a password reset link has been sent.';
  static const String backToSignIn = 'Back to Sign In';
  static const String alreadyHaveAccount = 'Already have an account? Sign In';
  static const String needAccount = 'New to KRISHIVEDA? Create Account';
  static const String verifyEmailTitle = 'Verify Your Email';
  static const String verifyEmailMessage =
      'We sent a verification link to your email address. Please verify it to activate online access.';
  static const String resendVerification = 'Resend Verification Email';
  static const String checkVerificationStatus = 'I Have Verified My Email';
  static const String configMissingBanner =
      'Supabase is not configured in this build. Pass SUPABASE_URL and '
      'SUPABASE_ANON_KEY via --dart-define to enable live authentication.';
  static const String offlineSessionBadge = 'Offline Session';
  static const String onlineSessionBadge = 'Online Session';
  static const String placeholderTitle = 'Account Ready';
  static const String placeholderSubtitle =
      'Authentication foundation is active. Role-specific dashboards will be added in the next phase.';
}
