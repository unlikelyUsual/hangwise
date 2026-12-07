import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/discover/swipe_deck.dart';
import 'package:hangwise/state/providers.dart';
import 'package:hangwise/theme/hangwise_theme.dart';
import 'package:hangwise/widgets/async_page.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final GlobalKey<SwipeDeckState> _deck = GlobalKey<SwipeDeckState>();

  void _refresh() {
    ref.read(deckSeenProvider.notifier).reset();
    ref.invalidate(companionsProvider);
  }

  void _onSwiped(Companion companion, SwipeDirection direction) {
    ref.read(deckSeenProvider.notifier).add(companion.id);
    if (direction == SwipeDirection.right) {
      // A like opens the full profile. The request form is linked from there.
      context.push('/companions/${companion.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final companions = ref.watch(companionsProvider);
    final seen = ref.watch(deckSeenProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text('Hangwise',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
              'Paid time for a public hangout. Not a sexual service and not a romance.',
              style: TextStyle(fontSize: 12)),
        ),
        Expanded(
          child: AsyncPage<List<Companion>>(
            value: companions,
            onRetry: () => ref.invalidate(companionsProvider),
            data: (rows) {
              final remaining =
                  rows.where((row) => !seen.contains(row.id)).toList();
              if (remaining.isEmpty) {
                return _EmptyDeck(
                    onRefresh: _refresh, hadCompanions: rows.isNotEmpty);
              }
              return Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: SwipeDeck(
                        key: _deck,
                        companions: remaining,
                        onSwiped: _onSwiped,
                        onInfo: (companion) =>
                            context.push('/companions/${companion.id}'),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RoundButton(
                          key: const Key('pass-button'),
                          tooltip: 'Pass',
                          icon: Icons.close,
                          color: const Color(0xFFE5484D),
                          size: 60,
                          onPressed: () =>
                              _deck.currentState?.swipe(SwipeDirection.left),
                        ),
                        const SizedBox(width: 20),
                        _RoundButton(
                          key: const Key('info-button'),
                          tooltip: 'View profile',
                          icon: Icons.info_outline,
                          color: const Color(0xFF3B82F6),
                          size: 46,
                          onPressed: () =>
                              context.push('/companions/${remaining.first.id}'),
                        ),
                        const SizedBox(width: 20),
                        _RoundButton(
                          key: const Key('request-button'),
                          tooltip: 'Like and view profile',
                          icon: Icons.calendar_month,
                          color: hangwiseTeal,
                          size: 60,
                          filled: true,
                          onPressed: () =>
                              _deck.currentState?.swipe(SwipeDirection.right),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.size,
    required this.onPressed,
    this.filled = false,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final double size;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? color : Colors.white,
        shape: CircleBorder(side: BorderSide(color: color, width: 2)),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon,
                color: filled ? Colors.white : color, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

class _EmptyDeck extends StatelessWidget {
  const _EmptyDeck({required this.onRefresh, required this.hadCompanions});

  final VoidCallback onRefresh;
  final bool hadCompanions;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_outlined, size: 56, color: hangwiseTeal),
            const SizedBox(height: 12),
            Text(
              hadCompanions
                  ? "You're all caught up"
                  : 'No companions are listed',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hadCompanions
                  ? 'You have seen every demo profile for now. Refresh to go through them again.'
                  : 'Seed the demo database to see fictional profiles, then refresh.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('refresh-button'),
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
