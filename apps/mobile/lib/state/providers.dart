import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangwise/config/app_config.dart';
import 'package:hangwise/data/api_client.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/domain/models.dart';
import 'package:http/http.dart' as http;

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// The signed-in demo persona. Null means signed out: the router sends the
/// user to the sign-in screen and no API call that needs auth is made.
class PersonaController extends Notifier<DemoPersona?> {
  @override
  DemoPersona? build() => null;

  /// Signing in as the admin persona starts an admin session. That session
  /// stays while the admin acts as other users, so the app can offer a way back.
  void select(DemoPersona persona) {
    if (persona.role == 'admin') ref.read(adminSessionProvider.notifier).start(persona);
    _switchTo(persona);
  }

  void signOut() {
    ref.read(adminSessionProvider.notifier).end();
    _switchTo(null);
  }

  /// Companions, bookings, and conversations watch [apiClientProvider], which
  /// watches this provider, so they reload for the new persona on their own.
  /// Do not invalidate them here: that would make this provider depend on
  /// providers that depend on it. Only the swipe deck's seen list needs a reset.
  void _switchTo(DemoPersona? next) {
    state = next;
    ref.read(deckSeenProvider.notifier).reset();
  }
}

final personaProvider = NotifierProvider<PersonaController, DemoPersona?>(PersonaController.new);

/// The admin who started this session, or null when the user signed in directly.
/// While this is set, [personaProvider] may hold a different user the admin is acting as.
class AdminSessionController extends Notifier<DemoPersona?> {
  @override
  DemoPersona? build() => null;

  void start(DemoPersona admin) => state = admin;

  void end() => state = null;
}

final adminSessionProvider = NotifierProvider<AdminSessionController, DemoPersona?>(AdminSessionController.new);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    persona: ref.watch(personaProvider),
    httpClient: ref.watch(httpClientProvider),
  );
});

final companionsProvider = FutureProvider<List<Companion>>((ref) {
  return ref.watch(apiClientProvider).listCompanions();
});

/// Companion ids the user has already swiped on in the Discover deck.
class DeckSeenController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String id) => state = {...state, id};

  void reset() => state = const {};
}

final deckSeenProvider = NotifierProvider<DeckSeenController, Set<String>>(DeckSeenController.new);

final bookingsProvider = FutureProvider<List<Booking>>((ref) {
  return ref.watch(apiClientProvider).listBookings();
});

final conversationsProvider = FutureProvider<List<ConversationSummary>>((ref) {
  return ref.watch(apiClientProvider).conversations();
});

final healthProvider = FutureProvider<HealthStatus>((ref) {
  return ref.watch(apiClientProvider).health();
});

final policyProvider = FutureProvider<Map<String, dynamic>>((ref) {
  return ref.watch(apiClientProvider).policy();
});
