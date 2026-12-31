String? validateLoginId(String raw) {
  final value = raw.trim().toLowerCase();
  if (value.isEmpty) return 'Enter a login username or email.';
  if (value.contains('@')) {
    final email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!email.hasMatch(value)) return 'Enter a valid email address.';
    return null;
  }
  final user = RegExp(r'^[a-z0-9][a-z0-9._-]{2,31}$');
  if (!user.hasMatch(value)) {
    return 'Use 3 to 32 letters, numbers, ".", "-" or "_" with no spaces.';
  }
  return null;
}

String toAuthEmail(String usernameOrEmail, {String domain = 'dpplhrms.local'}) {
  final value = usernameOrEmail.trim().toLowerCase();
  if (value.contains('@')) return value;
  return '$value@$domain';
}
