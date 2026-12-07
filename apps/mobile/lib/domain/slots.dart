import 'package:hangwise/domain/models.dart';

const _step = Duration(minutes: 30);
const minBookingMinutes = 60;
const maxBookingMinutes = 480;

/// Midnight UTC carrying the Bangkok calendar date of [instant]. A stable map key per day.
DateTime bangkokDayKey(DateTime instant) {
  final local = instant.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(local.year, local.month, local.day);
}

/// Start times in 30-minute steps that are still ahead of [now] and leave room for a one-hour date.
List<DateTime> startOptions(AvailabilityWindow window, DateTime now) {
  final latest = window.endsAt.subtract(const Duration(minutes: minBookingMinutes));
  final options = <DateTime>[];
  for (var time = window.startsAt; !time.isAfter(latest); time = time.add(_step)) {
    if (time.isAfter(now)) options.add(time);
  }
  return options;
}

/// End times for a date starting at [start]: at least one hour, at most eight, never past the window.
List<DateTime> endOptions(AvailabilityWindow window, DateTime start) {
  final longest = start.add(const Duration(minutes: maxBookingMinutes));
  final cap = longest.isBefore(window.endsAt) ? longest : window.endsAt;
  final options = <DateTime>[];
  for (var time = start.add(const Duration(minutes: minBookingMinutes)); !time.isAfter(cap); time = time.add(_step)) {
    options.add(time);
  }
  return options;
}

/// A sensible end for [start]: two hours when it fits, otherwise the latest allowed.
DateTime? defaultEnd(AvailabilityWindow window, DateTime start) {
  final options = endOptions(window, start);
  if (options.isEmpty) return null;
  final twoHours = start.add(const Duration(hours: 2));
  return options.contains(twoHours) ? twoHours : options.last;
}

/// The days a customer can actually book, one published window per Bangkok day.
class BookableDays {
  BookableDays._(this._byDay);

  factory BookableDays.from(List<AvailabilityWindow> windows, DateTime now) {
    final sorted = [...windows]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final byDay = <DateTime, AvailabilityWindow>{};
    for (final window in sorted) {
      if (startOptions(window, now).isEmpty) continue;
      byDay.putIfAbsent(bangkokDayKey(window.startsAt), () => window);
    }
    return BookableDays._(byDay);
  }

  final Map<DateTime, AvailabilityWindow> _byDay;

  bool get isEmpty => _byDay.isEmpty;

  /// Accepts any date whose year, month and day are the Bangkok day being asked about.
  bool isBookable(DateTime day) => _byDay.containsKey(DateTime.utc(day.year, day.month, day.day));

  AvailabilityWindow? windowOn(DateTime day) => _byDay[DateTime.utc(day.year, day.month, day.day)];

  /// First and last bookable day as plain dates, for a date picker's range.
  DateTime get firstDay => _plain(_byDay.keys.reduce((a, b) => a.isBefore(b) ? a : b));
  DateTime get lastDay => _plain(_byDay.keys.reduce((a, b) => a.isAfter(b) ? a : b));

  static DateTime _plain(DateTime key) => DateTime(key.year, key.month, key.day);
}
