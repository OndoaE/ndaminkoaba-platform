/// Client-side email format check used by the sign-in and register screens.
///
/// This only catches obvious typing mistakes before a request is sent, such
/// as a bare number, a missing "@", or a domain with no dot. The server
/// applies its own `@IsEmail()` check and remains the authority. It does not
/// prove that the address exists or belongs to the user.
final RegExp _emailPattern = RegExp(
  r"^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*"
  r'@([A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?\.)+[A-Za-z]{2,}$',
);

bool isValidEmail(String value) {
  final email = value.trim();
  if (email.isEmpty || email.length > 254) return false;
  return _emailPattern.hasMatch(email);
}
