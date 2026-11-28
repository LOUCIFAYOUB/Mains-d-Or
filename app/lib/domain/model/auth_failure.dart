enum AuthFailure implements Exception {
  missingEmail('Enter your email address.'),
  missingPassword('Enter your password.'),
  missingName('Enter your name.'),
  invalidCredentials('Check your email and password.'),
  emailNotConfirmed('Confirm your email before signing in.'),
  weakPassword('Choose a stronger password.'),
  rateLimited('Too many attempts. Wait and try again.'),
  requestInProgress('An authentication request is already running.'),
  resetUnavailable('Password reset is not configured for this build.'),
  sessionRequired('Sign in or open a valid password recovery link.'),
  reauthenticationRequired(
    'Verify your identity before changing the password.',
  ),
  unavailable('Authentication could not complete. Try again.');

  const AuthFailure(this.message);

  final String message;
}
