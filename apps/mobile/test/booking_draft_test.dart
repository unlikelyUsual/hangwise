import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/domain/booking_draft.dart';
import 'package:hangwise/domain/models.dart';

// 11:00 to 23:00 in Bangkok is 04:00Z to 16:00Z.
final _window = AvailabilityWindow(
  id: 'w',
  startsAt: DateTime.utc(2026, 11, 10, 4),
  endsAt: DateTime.utc(2026, 11, 10, 16),
  label: 'Tue',
);

BookingDraft _draft({int startHour = 4, int endHour = 6}) {
  return const BookingDraft().onDay(
    _window,
    startsAt: DateTime.utc(2026, 11, 10, startHour),
    endsAt: DateTime.utc(2026, 11, 10, endHour),
  );
}

void main() {
  test('requires a public venue, an area, and the policy acknowledgement', () {
    final draft = _draft();
    expect(draft.validate(), contains('public venue'));
    final named = draft.copyWith(venueName: 'Lumpini Park', venueArea: 'Pathum Wan');
    expect(named.validate(), contains('Acknowledge'));
    expect(named.copyWith(acknowledged: true).validate(), isNull);
  });

  test('asks for a date and range first', () {
    expect(const BookingDraft().validate(), contains('date and a time range'));
  });

  test('rejects a range that ends before it starts, or is too short or too long', () {
    final named = _draft().copyWith(venueName: 'Lumpini Park', venueArea: 'Pathum Wan', acknowledged: true);
    expect(named.copyWith(endsAt: DateTime.utc(2026, 11, 10, 4)).validate(), contains('after the start'));
    expect(named.copyWith(endsAt: DateTime.utc(2026, 11, 10, 4, 30)).validate(), contains('1 and 8 hours'));
    expect(_draft(startHour: 4, endHour: 13).copyWith(venueName: 'Lumpini Park', venueArea: 'Pathum Wan', acknowledged: true).validate(), contains('1 and 8 hours'));
  });

  test('rejects a range outside the published hours', () {
    final named = _draft().copyWith(venueName: 'Lumpini Park', venueArea: 'Pathum Wan', acknowledged: true);
    expect(named.copyWith(startsAt: DateTime.utc(2026, 11, 10, 3), endsAt: DateTime.utc(2026, 11, 10, 5)).validate(), contains('outside the published hours'));
    expect(named.copyWith(startsAt: DateTime.utc(2026, 11, 10, 15), endsAt: DateTime.utc(2026, 11, 10, 17)).validate(), contains('outside the published hours'));
  });

  test('estimates by the half hour and skips a price that is not a whole unit', () {
    final ninety = _draft().copyWith(endsAt: DateTime.utc(2026, 11, 10, 5, 30));
    expect(ninety.estimateMinor(150000), 225000);
    expect(ninety.estimateMinor(150001), isNull);
    expect(const BookingDraft().estimateMinor(150000), isNull);
  });

  test('switching day replaces the times but keeps what the user typed', () {
    final typed = _draft().copyWith(venueName: 'Lumpini Park', acknowledged: true);
    final nextDay = AvailabilityWindow(
      id: 'w2',
      startsAt: DateTime.utc(2026, 11, 11, 4),
      endsAt: DateTime.utc(2026, 11, 11, 16),
      label: 'Wed',
    );
    final moved = typed.onDay(nextDay, startsAt: DateTime.utc(2026, 11, 11, 4), endsAt: DateTime.utc(2026, 11, 11, 6));
    expect(moved.startsAt, DateTime.utc(2026, 11, 11, 4));
    expect(moved.venueName, 'Lumpini Park');
    expect(moved.acknowledged, isTrue);
  });
}
