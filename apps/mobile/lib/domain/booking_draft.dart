import 'package:hangwise/domain/models.dart';
import 'package:hangwise/domain/slots.dart';

class BookingDraft {
  const BookingDraft({
    this.startsAt,
    this.endsAt,
    this.windowStart,
    this.windowEnd,
    this.venueName = '',
    this.venueArea = '',
    this.note = '',
    this.acknowledged = false,
  });

  final DateTime? startsAt;
  final DateTime? endsAt;

  /// The companion's published hours for the chosen day.
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final String venueName;
  final String venueArea;
  final String note;
  final bool acknowledged;

  int? get durationMinutes {
    final start = startsAt;
    final end = endsAt;
    if (start == null || end == null) return null;
    return end.difference(start).inMinutes;
  }

  /// Null when the price would not be a whole minor unit. The server decides the real price.
  int? estimateMinor(int hourlyRateMinor) {
    final minutes = durationMinutes;
    if (minutes == null || minutes < minBookingMinutes) return null;
    final total = hourlyRateMinor * minutes;
    if (total % 60 != 0) return null;
    return total ~/ 60;
  }

  String? validate() {
    final start = startsAt;
    final end = endsAt;
    if (start == null || end == null) return 'Choose a date and a time range.';
    if (!end.isAfter(start)) return 'The end time must be after the start time.';
    final minutes = durationMinutes!;
    if (minutes < minBookingMinutes || minutes > maxBookingMinutes) return 'Choose between 1 and 8 hours.';
    final opens = windowStart;
    final closes = windowEnd;
    if ((opens != null && start.isBefore(opens)) || (closes != null && end.isAfter(closes))) {
      return 'That time is outside the published hours.';
    }
    if (venueName.trim().length < 2) return 'Name a public venue.';
    if (venueArea.trim().length < 2) return 'Name the area.';
    if (!acknowledged) return 'Acknowledge the public-date policy before requesting.';
    return null;
  }

  /// Switch to another day. The times are replaced because the old ones belong to the old day.
  BookingDraft onDay(AvailabilityWindow window, {required DateTime startsAt, required DateTime endsAt}) {
    return BookingDraft(
      startsAt: startsAt,
      endsAt: endsAt,
      windowStart: window.startsAt,
      windowEnd: window.endsAt,
      venueName: venueName,
      venueArea: venueArea,
      note: note,
      acknowledged: acknowledged,
    );
  }

  BookingDraft copyWith({
    DateTime? startsAt,
    DateTime? endsAt,
    String? venueName,
    String? venueArea,
    String? note,
    bool? acknowledged,
  }) {
    return BookingDraft(
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      windowStart: windowStart,
      windowEnd: windowEnd,
      venueName: venueName ?? this.venueName,
      venueArea: venueArea ?? this.venueArea,
      note: note ?? this.note,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }
}
