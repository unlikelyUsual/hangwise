import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/discover/discover_screen.dart';
import 'package:hangwise/features/discover/swipe_deck.dart';
import 'package:hangwise/state/providers.dart';

Companion _person(String id, String name, {int rate = 150000}) {
  return Companion(
    id: id,
    userId: 'user-$id',
    publicName: name,
    ageYears: 29,
    ageVerified: false,
    identityVerified: false,
    headline: 'Coffee, bookshops, one museum',
    bio: 'Fictional companion.',
    city: 'Bangkok',
    area: 'Pathum Wan',
    hourlyRateMinor: rate,
    currency: 'THB',
    languages: const ['English', 'Thai'],
    boundaries: 'Public places only.',
  );
}

final _people = [
  _person('a', 'Maya Srisai'),
  _person('b', 'Arun Desai', rate: 120000)
];

Widget _screen() {
  return ProviderScope(
    overrides: [companionsProvider.overrideWith((ref) async => _people)],
    child: const MaterialApp(home: Scaffold(body: DiscoverScreen())),
  );
}

void main() {
  testWidgets('renders a full card with name, age, place and point chips',
      (tester) async {
    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    Finder inTop(Finder matching) => find.descendant(of: find.byKey(const Key('swipe-card-top')), matching: matching);
    expect(inTop(find.textContaining('Maya Srisai')), findsOneWidget);
    expect(inTop(find.textContaining('29')), findsOneWidget);
    expect(inTop(find.text('Pathum Wan, Bangkok')), findsOneWidget);
    expect(inTop(find.text('1,500.00 THB / hour')), findsOneWidget);
    expect(inTop(find.text('English, Thai')), findsOneWidget);
    expect(inTop(find.text('Coffee')), findsOneWidget);
    expect(inTop(find.text('Age & ID not verified')), findsOneWidget);
    expect(find.byKey(const Key('pass-button')), findsOneWidget);
    expect(find.byKey(const Key('info-button')), findsOneWidget);
    expect(find.byKey(const Key('request-button')), findsOneWidget);
    expect(find.textContaining('Not a sexual service'), findsOneWidget);
  });

  testWidgets('the pass button moves to the next card', (tester) async {
    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pass-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Maya Srisai'), findsNothing);
    expect(find.textContaining('Arun Desai'), findsOneWidget);
  });

  testWidgets(
      'passing everyone shows the empty state and refresh brings the cards back',
      (tester) async {
    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pass-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pass-button')));
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsOneWidget);
    await tester.tap(find.byKey(const Key('refresh-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Maya Srisai'), findsOneWidget);
  });

  testWidgets(
      'the deck reports a like for the request button and a drag to the right',
      (tester) async {
    final key = GlobalKey<SwipeDeckState>();
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 560,
            child: SwipeDeck(
              key: key,
              companions: _people,
              onSwiped: (companion, direction) =>
                  events.add('${direction.name}:${companion.publicName}'),
              onInfo: (_) {},
            ),
          ),
        ),
      ),
    );
    key.currentState!.swipe(SwipeDirection.right);
    await tester.pumpAndSettle();
    expect(events, ['right:Maya Srisai']);
    await tester.drag(
        find.byKey(const Key('swipe-card-top')), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(events.last, 'left:Maya Srisai');
  });

  testWidgets('a short drag springs back without swiping', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 560,
            child: SwipeDeck(
                companions: _people,
                onSwiped: (c, d) => events.add(d.name),
                onInfo: (_) {}),
          ),
        ),
      ),
    );
    await tester.drag(
        find.byKey(const Key('swipe-card-top')), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(events, isEmpty);
  });

  testWidgets(
      'tapping the right side of the photo shows the next photo and the left side goes back',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_screen());
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('swipe-card-top')), matching: find.bySemanticsLabel(RegExp('Photo 1 of 3'))), findsOneWidget);
    final card = find.byKey(const Key('swipe-card-top'));
    final rect = tester.getRect(card);
    await tester.tapAt(Offset(rect.right - 20, rect.top + 150));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('swipe-card-top')), matching: find.bySemanticsLabel(RegExp('Photo 2 of 3'))), findsOneWidget);
    await tester.tapAt(Offset(rect.left + 20, rect.top + 150));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('swipe-card-top')), matching: find.bySemanticsLabel(RegExp('Photo 1 of 3'))), findsOneWidget);
    handle.dispose();
  });
}
