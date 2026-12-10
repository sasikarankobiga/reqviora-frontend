import '../../../core/network/api_client.dart';

const emailVerificationRequiredMessage =
    'Verify your email before signing in. Check your inbox or request a new verification email.';
const secureBackendRequiredMessage =
    'This release requires a secure HTTPS server. Contact the administrator to correct the application configuration.';
const invalidBackendConfigurationMessage =
    'The application server address is not configured correctly. Contact the administrator.';

/// User-friendly authentication errors.
/// Backend HTTP status codes are preserved by ApiException.
String authErrorMessage(Object error) {
  if (error is! ApiException) {
    return 'Something went wrong. Please try again.';
  }

  switch (error.statusCode) {
    case 0:
      if (error.message ==
          'Production mode requires HTTPS and real authentication.') {
        return secureBackendRequiredMessage;
      }
      if (error.message == 'Invalid backend configuration.') {
        return invalidBackendConfigurationMessage;
      }
      return 'Cannot connect to the REQVIORA server. '
          'Please check your connection or contact the administrator.';

    case 400:
    case 422:
      return 'The request could not be processed. '
          'Please review your details and try again.';

    case 401:
      if (error.message == 'email_verification_required' ||
          error.message == 'email_verification_required (HTTP 401)') {
        return emailVerificationRequiredMessage;
      }
      return 'Sign in was unsuccessful. '
          'Please check your credentials and account status.';

    case 403:
      return 'Your account does not have permission '
          'to complete this action.';

    case 404:
      return 'The requested authentication service '
          'is unavailable. Please contact the administrator.';

    case 409:
      return 'The request conflicts with an existing account or operation '
          '(HTTP 409). '
          'Try to sign in or resend the verification email. '
          'Contact support if the problem continues.';

    case 424:
      return 'Your account was created, but the verification email '
          'request could not be confirmed. Check your inbox first. '
          'Do not register again. Contact support if no email arrives.';

    case 429:
      return 'Too many requests. Please try again later.';

    default:
      if (error.statusCode >= 500) {
        return 'The authentication server encountered a problem. '
            'Please try again later.';
      }

      return 'Authentication request failed '
          '(HTTP ${error.statusCode}). Please try again.';
  }
}
