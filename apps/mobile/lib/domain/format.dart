String formatMinor(int minor, String currency) {
  final negative = minor < 0;
  final absolute = minor.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final digits = whole.toString();
  final grouped = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) grouped.write(',');
    grouped.write(digits[index]);
  }
  return '${negative ? '-' : ''}$grouped.$fraction $currency';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Mon 10 Nov 2026" for the Bangkok calendar day containing [instant].
String formatBangkokDay(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  return '${_weekdays[local.weekday - 1]} ${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}

/// "HH:mm" in Asia/Bangkok. With [endOfRange], Bangkok midnight reads "24:00".
String formatBangkokTime(DateTime instant, {bool endOfRange = false}) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  if (endOfRange && local.hour == 0 && local.minute == 0) return '24:00';
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String formatBangkok(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute Asia/Bangkok';
}
