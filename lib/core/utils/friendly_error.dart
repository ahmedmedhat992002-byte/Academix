/// Turns raw exceptions (Supabase/Postgrest/network) into short,
/// user-readable messages. Never show exception text directly in the UI.
String friendlyError(Object? error) {
  final raw = error?.toString() ?? '';
  final text = raw.toLowerCase();

  if (text.contains('invalid login credentials')) {
    return 'Incorrect email or password. Please check and try again.';
  }
  if (text.contains('email not confirmed')) {
    return 'Please confirm your email first, then sign in.';
  }
  if (text.contains('user already registered') ||
      text.contains('already been registered')) {
    return 'This email is already registered. Try signing in instead.';
  }
  if (text.contains('password should be at least') ||
      text.contains('weak password')) {
    return 'Password is too weak. Use at least 6 characters.';
  }
  if (text.contains('invalid email') || text.contains('email_address_invalid')) {
    return 'That email address does not look valid.';
  }
  if (text.contains('rate limit') || text.contains('too many requests')) {
    return 'Too many attempts. Please wait a minute and try again.';
  }
  if (text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('network') ||
      text.contains('connection') ||
      text.contains('timeout')) {
    return 'No internet connection. Check your network and try again.';
  }
  if (text.contains('p0001') || text.contains('select valid')) {
    return 'Please choose valid, different courses for this term.';
  }
  if (text.contains('duplicate') || text.contains('unique')) {
    return 'This record already exists.';
  }
  if (text.contains('permission') ||
      text.contains('row-level security') ||
      text.contains('not authorized') ||
      text.contains('403')) {
    return 'You do not have permission to do this.';
  }
  if (text.contains('jwt') || text.contains('session') && text.contains('expired')) {
    return 'Your session expired. Please sign in again.';
  }
  // Strip exception class prefixes if a short readable message remains.
  final cleaned = raw
      .replaceAll(RegExp(r'^[A-Za-z]+Exception\(message:\s*'), '')
      .replaceAll(RegExp(r',\s*code:.*$'), '')
      .trim();
  if (cleaned.isNotEmpty &&
      cleaned.length <= 120 &&
      !cleaned.contains('Exception') &&
      !cleaned.contains('{')) {
    return cleaned;
  }
  return 'Something went wrong. Please try again.';
}
