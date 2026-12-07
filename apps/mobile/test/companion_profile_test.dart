import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/companions/companion_screen.dart';

const _person = Companion(
  id: 'a',
  userId: 'user-a',
  publicName: 'Arun Desai',
  ageYears: 31,
  ageVerified: false,
  identityVerified: false,
  headline: 'Parks, street food, jazz',
  bio: 'Fictional companion who likes long walks.',
  city: 'Bangkok',
  area: 'Khlong Toei',
  hourlyRateMinor: 120000,
  currency: 'THB',
  languages: ['English', 'Thai'],
  boundaries: 'Public places only.',
);

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [companionProvider('a').overrideWith((ref) async => _person)],
      child: const MaterialApp(home: Scaffold(body: CompanionScreen(id: 'a'))),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows a photo header, name and age, and the details sections', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('profile-photos')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-progress-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-progress-2')), findsOneWidget);
    expect(find.textContaining('Arun Desai'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Fictional companion who likes long walks.'), findsOneWidget);
    expect(find.text('Boundaries'), findsOneWidget);
    expect(find.text('Khlong Toei, Bangkok'), findsOneWidget);
    expect(find.text('1,200.00 THB / hour'), findsOneWidget);
    expect(find.text('Request a public date'), findsOneWidget);
  });

  testWidgets('more photos sit between the sections', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('profile-photo-1')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('profile-photo-2')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('profile-photo-2')), findsOneWidget);
  });

  testWidgets('tapping the right side of the header moves to the next photo', (tester) async {
    await _pump(tester);
    final header = tester.getRect(find.byKey(const Key('profile-photos')));
    await tester.tapAt(Offset(header.right - 40, header.center.dy));
    await tester.pumpAndSettle();
    final progress = tester.widget<Container>(find.byKey(const ValueKey('profile-progress-1')));
    expect((progress.decoration as BoxDecoration).color, Colors.white);
    await tester.tapAt(Offset(header.left + 40, header.center.dy));
    await tester.pumpAndSettle();
    final first = tester.widget<Container>(find.byKey(const ValueKey('profile-progress-0')));
    expect((first.decoration as BoxDecoration).color, Colors.white);
  });
}
