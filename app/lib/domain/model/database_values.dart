num databaseNumber(Object? value) {
  final number = value is num ? value : num.tryParse(value.toString());
  if (number == null || !number.isFinite) {
    throw const FormatException('Invalid database number.');
  }
  return number;
}
