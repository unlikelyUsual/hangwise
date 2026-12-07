import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/domain/format.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/domain/slots.dart';

AvailabilityWindow _window(int day, {int startHour = 4, int endHour = 16}) {
  return AvailabilityWindow(
    id: 'w$day',
    startsAt: DateTime.utc(2026, 11, day, startHour),
    endsAt: DateTime.utc(2026, 11, day, endHour),
    label: 'day $day',
  );
}

void main() {
  // 2026-11-09 at 02:00Z is 09:00 in Bangkok.
  final now = DateTime.utc(2026, 11, 9, 2);

  test('start options run in half-hour steps and leave an hour before closing', () {
    final options = startOptions(_window(10), now);
    expect(formatBangkokTime(options.first), '11:00');
    expect(formatBangkokTime(options.last), '22:00');
    expect(options.length, 23);
  });

  test('start options skip times that have already passed', () {
    // 14:10 Bangkok on the 10th.
    final later = DateTime.utc(2026, 11, 10, 7, 10);
    final options = startOptions(_window(10), later);
    expect(formatBangkokTime(options.first), '14:30');
  });

  test('end options are one to eight hours and stay inside the window', () {
    final window = _window(10);
    final start = DateTime.utc(2026, 11, 10, 4);
    final options = endOptions(window, start);
    expect(formatBangkokTime(options.first), '12:00');
    expect(formatBangkokTime(options.last), '19:00');
    final late = endOptions(window, DateTime.utc(2026, 11, 10, 13));
    expect(formatBangkokTime(late.last, endOfRange: true), '23:00');
  });

  test('closing at midnight reads 24:00 and is allowed', () {
    final window = _window(10, startHour: 4, endHour: 17);
    final options = endOptions(window, DateTime.utc(2026, 11, 10, 15));
    expect(formatBangkokTime(options.last, endOfRange: true), '24:00');
    expect(formatBangkokTime(options.last), '00:00');
  });

  test('the default end is two hours when it fits, else the latest allowed', () {
    final window = _window(10);
    expect(defaultEnd(window, DateTime.utc(2026, 11, 10, 4)), DateTime.utc(2026, 11, 10, 6));
    expect(defaultEnd(window, DateTime.utc(2026, 11, 10, 15)), DateTime.utc(2026, 11, 10, 16));
  });

  test('only days with a bookable start can be picked', () {
    final days = BookableDays.from(
      [
        _window(8), // already over
        AvailabilityWindow(
          id: 'w9',
          startsAt: DateTime.utc(2026, 11, 9, 4),
          endsAt: DateTime.utc(2026, 11, 9, 4, 30), // half an hour: too short to book
          label: 'short',
        ),
        _window(10),
        _window(12),
      ],
      now,
    );
    expect(days.isBookable(DateTime(2026, 11, 8)), isFalse);
    expect(days.isBookable(DateTime(2026, 11, 9)), isFalse);
    expect(days.isBookable(DateTime(2026, 11, 10)), isTrue);
    expect(days.isBookable(DateTime(2026, 11, 11)), isFalse);
    expect(days.isBookable(DateTime(2026, 11, 12)), isTrue);
    expect(days.firstDay, DateTime(2026, 11, 10));
    expect(days.lastDay, DateTime(2026, 11, 12));
    expect(days.windowOn(DateTime(2026, 11, 12))?.id, 'w12');
  });

  test('a window with no future start leaves no bookable days', () {
    final days = BookableDays.from([_window(8)], now);
    expect(days.isEmpty, isTrue);
  });

  test('formats the Bangkok day and time', () {
    expect(formatBangkokDay(DateTime.utc(2026, 11, 10, 4)), 'Tue 10 Nov 2026');
    // 20:00Z is already the next day in Bangkok.
    expect(formatBangkokDay(DateTime.utc(2026, 11, 10, 20)), 'Wed 11 Nov 2026');
    expect(formatBangkokTime(DateTime.utc(2026, 11, 10, 4, 30)), '11:30');
  });
}
