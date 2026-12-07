import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangwise/app.dart';
import 'package:hangwise/data/api_exception.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/routing/app_router.dart';
import 'package:hangwise/state/providers.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  // A tall surface keeps long lists, like Account, fully on screen.
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        companionsProvider.overrideWith((ref) async => <Companion>[]),
        healthProvider.overrideWith((ref) async => throw ApiException('offline')),
      ],
      child: const HangwiseApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('asks for sign-in before Discover is shown', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Sign in to Hangwise'), findsOneWidget);
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.byKey(const Key('sign-in-admin')), findsOneWidget);
    expect(find.text('Developer sign-in'), findsNothing);
    expect(find.byKey(const Key('sign-in-customer-Alex Demo')), findsNothing);
    expect(find.text('No companions are listed'), findsNothing);
  });

  testWidgets('sign-in looks like a login and Continue is honest that email is not set up', (tester) async {
    await _pumpApp(tester);
    expect(find.byKey(const Key('sign-in-email')), findsOneWidget);
    expect(find.text('Developer sign-in'), findsNothing);

    await tester.tap(find.byKey(const Key('sign-in-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('sign-in-email')), 'alex@example.com');
    await tester.tap(find.byKey(const Key('sign-in-continue')));
    await tester.pumpAndSettle();
    expect(find.textContaining('not set up yet'), findsOneWidget);
    expect(find.text('Sign in to Hangwise'), findsOneWidget);
  });

  testWidgets('a tester signs in as admin, picks a user, sees Discover, and can sign out', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byKey(const Key('sign-in-admin')));
    await tester.pumpAndSettle();
    expect(find.text('Act as a user'), findsOneWidget);

    await tester.tap(find.byKey(const Key('act-as-Alex Demo')));
    await tester.pumpAndSettle();
    expect(find.text('No companions are listed'), findsOneWidget);
    expect(find.textContaining('Admin acting as Alex Demo'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-button')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to Hangwise'), findsOneWidget);
  });

  testWidgets('an admin signs in, acts as a user, and goes back to admin', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byKey(const Key('sign-in-admin')));
    await tester.pumpAndSettle();
    expect(find.text('Act as a user'), findsOneWidget);
    expect(find.byKey(const Key('act-as-Admin Demo')), findsNothing);

    await tester.tap(find.byKey(const Key('act-as-Alex Demo')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Admin acting as Alex Demo'), findsOneWidget);
    expect(find.text('No companions are listed'), findsOneWidget);

    await tester.tap(find.byKey(const Key('back-to-admin')));
    await tester.pumpAndSettle();
    expect(find.text('Act as a user'), findsOneWidget);
    expect(find.textContaining('Admin acting as'), findsNothing);
  });

  testWidgets('a regular user cannot open the admin screen', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(HangwiseApp)));
    // There is no direct persona picker on sign-in anymore, so select a
    // regular user the same way the provider still allows in code.
    container.read(personaProvider.notifier).select(DemoPersona.alex);
    await tester.pumpAndSettle();
    expect(find.text('No companions are listed'), findsOneWidget);

    container.read(routerProvider).go('/admin');
    await tester.pumpAndSettle();

    expect(find.text('Act as a user'), findsNothing);
    expect(find.text('No companions are listed'), findsOneWidget);
  });
}
