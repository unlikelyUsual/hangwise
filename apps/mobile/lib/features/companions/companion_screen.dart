import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/domain/format.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/discover/placeholder_portrait.dart';
import 'package:hangwise/state/providers.dart';
import 'package:hangwise/widgets/async_page.dart';

final companionProvider = FutureProvider.family<Companion, String>((ref, id) {
  return ref.watch(apiClientProvider).companion(id);
});

/// Photos shown when the API sends none. Matches the swipe card.
const _placeholderPhotoCount = 3;

int _photoCount(Companion person) => person.photoUrls.isEmpty ? _placeholderPhotoCount : person.photoUrls.length;

/// One photo, or the drawn placeholder when there is no URL or it fails to load.
class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.person, required this.index});

  final Companion person;
  final int index;

  @override
  Widget build(BuildContext context) {
    final fallback = PlaceholderPortrait(seed: person.id, index: index);
    if (person.photoUrls.isEmpty) return fallback;
    return Image.network(
      person.photoUrls[index],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}

/// A profile laid out like a dating app: a swipeable photo header, then
/// sections with more photos between them. The request button stays pinned.
class CompanionScreen extends ConsumerWidget {
  const CompanionScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companion = ref.watch(companionProvider(id));
    return AsyncPage<Companion>(
      value: companion,
      onRetry: () => ref.invalidate(companionProvider(id)),
      data: (person) => Column(
        children: [
          Expanded(child: _ProfileBody(person: person)),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('request-date-button'),
                  onPressed: () => context.push('/companions/${person.id}/request'),
                  child: const Text('Request a public date'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.person});

  final Companion person;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = _photoCount(person);
    final verified = person.ageVerified && person.identityVerified;
    final activities = person.headline
        .split(RegExp(r'[,·]'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    // Photos after the header are spread between the text sections, Bumble style.
    final extra = [for (var i = 1; i < count; i++) i];
    Widget? nextPhoto() {
      if (extra.isEmpty) return null;
      final index = extra.removeAt(0);
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: _InlinePhoto(key: Key('profile-photo-$index'), person: person, index: index),
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _PhotoHeader(person: person, count: count),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(icon: Icons.place_outlined, text: '${person.area}, ${person.city}'),
                  _InfoChip(
                    icon: Icons.payments_outlined,
                    text: '${formatMinor(person.hourlyRateMinor, person.currency)} / hour',
                    strong: true,
                  ),
                  if (person.languages.isNotEmpty) _InfoChip(icon: Icons.translate, text: person.languages.join(', ')),
                  _InfoChip(
                    icon: verified ? Icons.verified : Icons.shield_outlined,
                    text: verified ? 'Age & ID verified' : 'Age & ID not verified',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Fictional adult. Age and identity are not verified.', style: theme.textTheme.bodySmall),
              const SizedBox(height: 20),
              _Section(title: 'About', child: Text(person.bio)),
              if (activities.isNotEmpty) ...[
                const SizedBox(height: 16),
                _Section(
                  title: 'Into',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final activity in activities) Chip(label: Text(activity))],
                  ),
                ),
              ],
              if (nextPhoto() case final photo?) photo,
              const SizedBox(height: 16),
              _Section(title: 'Boundaries', child: Text(person.boundaries)),
              if (nextPhoto() case final photo?) photo,
              for (final index in extra)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: _InlinePhoto(key: Key('profile-photo-$index'), person: person, index: index),
                ),
              const SizedBox(height: 16),
              Text(
                'The server snapshots the price when you request. Platform fee: unknown.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

/// Full-width swipeable photos with progress bars, the name over the bottom, and a back button.
class _PhotoHeader extends StatefulWidget {
  const _PhotoHeader({required this.person, required this.count});

  final Companion person;
  final int count;

  @override
  State<_PhotoHeader> createState() => _PhotoHeaderState();
}

class _PhotoHeaderState extends State<_PhotoHeader> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(TapUpDetails details, double width) {
    final target = details.localPosition.dx < width / 2 ? _page - 1 : _page + 1;
    if (target < 0 || target >= widget.count) return;
    _controller.animateToPage(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return AspectRatio(
          aspectRatio: 4 / 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _step(details, width),
                child: PageView.builder(
                  key: const Key('profile-photos'),
                  controller: _controller,
                  itemCount: widget.count,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) => _ProfilePhoto(person: person, index: index),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Color(0xE6000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Semantics(
                  label: 'Photo ${_page + 1} of ${widget.count}',
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.count; i++)
                        Expanded(
                          child: Container(
                            key: ValueKey('profile-progress-$i'),
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: i == _page ? Colors.white : Colors.white38,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 22,
                left: 8,
                child: IconButton.filledTonal(
                  key: const Key('profile-back'),
                  tooltip: 'Back',
                  style: IconButton.styleFrom(backgroundColor: Colors.black38, foregroundColor: Colors.white),
                  onPressed: () => context.canPop() ? context.pop() : context.go('/discover'),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              if (person.photoUrls.isEmpty)
                const Positioned(
                  top: 30,
                  right: 14,
                  child: IgnorePointer(
                    child: Text(
                      'Illustrated placeholder',
                      style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 18,
                child: IgnorePointer(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: person.publicName, style: const TextStyle(fontWeight: FontWeight.w800)),
                        TextSpan(text: '  ${person.ageYears}', style: const TextStyle(fontWeight: FontWeight.w400)),
                      ],
                    ),
                    style: const TextStyle(color: Colors.white, fontSize: 32, height: 1.1),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InlinePhoto extends StatelessWidget {
  const _InlinePhoto({super.key, required this.person, required this.index});

  final Companion person;
  final int index;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(aspectRatio: 4 / 5, child: _ProfilePhoto(person: person, index: index)),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text, this.strong = false});

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: strong ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: TextStyle(fontWeight: strong ? FontWeight.w700 : FontWeight.w500))),
        ],
      ),
    );
  }
}
