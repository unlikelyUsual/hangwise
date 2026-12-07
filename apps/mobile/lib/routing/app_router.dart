import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/features/account/account_screen.dart';
import 'package:hangwise/features/account/my_hours_screen.dart';
import 'package:hangwise/features/bookings/booking_request_screen.dart';
import 'package:hangwise/features/bookings/bookings_screen.dart';
import 'package:hangwise/features/companions/companion_screen.dart';
import 'package:hangwise/demo/personas.dart';
import 'package:hangwise/features/admin/admin_screen.dart';
import 'package:hangwise/features/auth/sign_in_screen.dart';
import 'package:hangwise/features/discover/discover_screen.dart';
import 'package:hangwise/state/providers.dart';
import 'package:hangwise/features/messages/messages_screen.dart';
import 'package:hangwise/features/safety/safety_screen.dart';
import 'package:hangwise/widgets/acting_as_banner.dart';
import 'package:hangwise/widgets/demo_banner.dart';

final routerProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;
  // Sign-in and sign-out change the redirect decision, so re-run it.
  ref.listen<DemoPersona?>(personaProvider, (_, __) => router.refresh());
  ref.listen<DemoPersona?>(adminSessionProvider, (_, __) => router.refresh());
  router = GoRouter(
    initialLocation: '/discover',
    redirect: (context, state) {
      final persona = ref.read(personaProvider);
      final admin = ref.read(adminSessionProvider);
      final path = state.uri.path;
      if (persona == null) return path == '/sign-in' ? null : '/sign-in';
      // After sign-in, an admin lands on the act-as screen and everyone else on Discover.
      if (path == '/sign-in') return admin != null && persona.id == admin.id ? '/admin' : '/discover';
      // Only an admin session may open the act-as screen.
      if (path == '/admin' && admin == null) return '/discover';
      return null;
    },
    routes: [
      GoRoute(path: '/sign-in', builder: (context, state) => const SignInScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/admin', builder: (context, state) => const AdminScreen()),
          GoRoute(path: '/discover', builder: (context, state) => const DiscoverScreen()),
          GoRoute(
            path: '/companions/:id',
            builder: (context, state) => CompanionScreen(id: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'request',
                builder: (context, state) => BookingRequestScreen(companionId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(path: '/bookings', builder: (context, state) => const BookingsScreen()),
          GoRoute(
            path: '/bookings/:id',
            builder: (context, state) => BookingDetailScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(path: '/messages', builder: (context, state) => const MessagesScreen()),
          GoRoute(
            path: '/messages/:id',
            builder: (context, state) => ThreadScreen(conversationId: state.pathParameters['id']!),
          ),
          GoRoute(path: '/account', builder: (context, state) => const AccountScreen()),
          GoRoute(path: '/my-hours', builder: (context, state) => const MyHoursScreen()),
          GoRoute(path: '/safety', builder: (context, state) => const SafetyScreen()),
        ],
      ),
    ],
  );
  return router;
});

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  int get _index {
    if (location.startsWith('/bookings')) return 1;
    if (location.startsWith('/messages')) return 2;
    if (location.startsWith('/account') || location.startsWith('/safety') || location.startsWith('/my-hours')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const DemoBanner(),
            const ActingAsBanner(),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          switch (index) {
            case 1:
              context.go('/bookings');
            case 2:
              context.go('/messages');
            case 3:
              context.go('/account');
            default:
              context.go('/discover');
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Bookings'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Messages'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}
