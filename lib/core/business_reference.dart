/// Reads an optional, display-only reference from a server response.
String? readBusinessReference(Object? value, String prefix) {
  if (value is! String || !value.startsWith('$prefix-')) return null;
  final number = value.substring(prefix.length + 1);
  return RegExp(r'^[0-9]{6,19}$').hasMatch(number) ? value : null;
}
