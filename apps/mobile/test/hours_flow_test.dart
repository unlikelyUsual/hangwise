import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/config/app_config.dart';
import 'package:hangwise/data/api_client.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/domain/slots.dart';
import 'package:hangwise/features/account/my_hours_screen.dart';
import 'package:hangwise/features/bookings/booking_request_screen.dart';
import 'package:hangwise/features/companions/companion_screen.dart';
import 'package:hangwise/state/providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _person = Companion(
  id: 'a',
  userId: 'user-a',
  publicName: 'Maya Srisai',
  ageYears: 29,
  ageVerified: false,
  identityVerified: false,
  headline: 'Coffee',
  bio: 'Fictional companion.',
  city: 'Bangkok',
  area: 'Pathum Wan',
  hourlyRateMinor: 150000,
  currency: 'THB',
  languages: ['English'],
  boundaries: 'Public places only.',
);

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 11:00 to 23:00 Bangkok for each of the next [count] days, starting tomorrow.
List<AvailabilityWindow> _windows({int count = 3}) {
  final today = bangkokDayKey(DateTime.now().toUtc());
  return [
    for (var day = 1; day <= count; day++)
      AvailabilityWindow(
        id: 'w$day',
        startsAt: today.add(Duration(days: day, hours: 4)),
        endsAt: today.add(Duration(days: day, hours: 16)),
        label: 'day $day',
      ),
  ];
}

Finder _in(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text));

void main() {
  testWidgets('the booking form takes one date, then a From and To range', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companionProvider('a').overrideWith((ref) async => _person),
          availabilityProvider('a').overrideWith((ref) async => _windows()),
        ],
        child: const MaterialApp(home: Scaffold(body: BookingRequestScreen(companionId: 'a'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('start-time')), findsNothing);
    expect(find.text('Choose a date'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pick-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // The first bookable day opens with the default 11:00 start and a two hour range.
    expect(_in(const Key('start-time'), '11:00'), findsOneWidget);
    expect(_in(const Key('end-time'), '13:00'), findsOneWidget);
    expect(find.textContaining('Open 11:00 to 23:00'), findsOneWidget);
    expect(find.textContaining('Estimate 3,000.00 THB'), findsOneWidget);

    // Eight hours is the longest range from 11:00, so 19:30 is not offered.
    await tester.tap(find.byKey(const Key('end-time')));
    await tester.pumpAndSettle();
    expect(find.text('19:00'), findsWidgets);
    expect(find.text('19:30'), findsNothing);
    await tester.tap(find.text('13:00').last);
    await tester.pumpAndSettle();

    // Moving From keeps the end when it still fits.
    await tester.tap(find.byKey(const Key('start-time')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12:00').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Estimate 1,500.00 THB'), findsOneWidget);

    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(find.text('Name a public venue.'), findsOneWidget);
  });

  testWidgets('a companion changes their hours and saves them', (tester) async {
    _tall(tester);
    Map<String, dynamic>? sent;
    final client = ApiClient(
      config: const AppConfig(baseUrl: 'http://127.0.0.1:3000', devSecret: 'hangwise-dev-secret'),
      persona: DemoPersona.maya,
      httpClient: MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/v1/companions/me/hours');
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'opensAt': sent!['opensAt'], 'closesAt': sent!['closesAt'], 'timezone': 'Asia/Bangkok', 'daysAhead': 14, 'isDefault': false, 'demo': true}),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          myHoursProvider.overrideWith(
            (ref) async => const CompanionHours(opensAt: '11:00', closesAt: '23:00', daysAhead: 14, isDefault: true),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: MyHoursScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('opens-at')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12:30').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-hours')));
    await tester.pumpAndSettle();

    expect(sent, {'opensAt': '12:30', 'closesAt': '23:00'});
    expect(find.textContaining('Saved. Open 12:30 to 23:00'), findsOneWidget);
  });
}
