import 'package:flutter/material.dart';
import 'package:hangwise/domain/format.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/discover/placeholder_portrait.dart';

/// A full-bleed companion card: photo fills the card, a dark gradient sits at
/// the bottom, and the details are shown as icon chips on top of it.
///
/// Only fields the API returns are shown. There is no rating, distance, or
/// interest list in the API, so none is drawn.
class CompanionSwipeCard extends StatefulWidget {
  const CompanionSwipeCard(
      {super.key, required this.companion, required this.onInfo});

  final Companion companion;
  final VoidCallback onInfo;

  @override
  State<CompanionSwipeCard> createState() => _CompanionSwipeCardState();
}

class _CompanionSwipeCardState extends State<CompanionSwipeCard> {
  int _photo = 0;

  int get _photoCount => widget.companion.photoUrls.isEmpty
      ? 3
      : widget.companion.photoUrls.length;

  void _cycle(TapUpDetails details, double width) {
    setState(() {
      if (details.localPosition.dx < width / 2) {
        _photo = (_photo - 1).clamp(0, _photoCount - 1);
      } else {
        _photo = (_photo + 1).clamp(0, _photoCount - 1);
      }
    });
  }

  Widget _photoLayer() {
    final companion = widget.companion;
    final fallback = PlaceholderPortrait(seed: companion.id, index: _photo);
    if (companion.photoUrls.isEmpty) return fallback;
    return Image.network(
      companion.photoUrls[_photo],
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stack) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final companion = widget.companion;
    final activities = companion.headline
        .split(RegExp(r'[,·]'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .take(4)
        .toList();
    final verified = companion.ageVerified && companion.identityVerified;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _cycle(details, width),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child:
                      KeyedSubtree(key: ValueKey(_photo), child: _photoLayer()),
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
                    label: 'Photo ${_photo + 1} of $_photoCount',
                    child: Row(
                      children: [
                        for (var i = 0; i < _photoCount; i++)
                          Expanded(
                            child: Container(
                              key: ValueKey('progress-$i'),
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color:
                                    i == _photo ? Colors.white : Colors.white38,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (companion.photoUrls.isEmpty)
                  const Positioned(
                    top: 22,
                    right: 14,
                    child: IgnorePointer(
                      child: Text('Illustrated placeholder',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                      text: companion.publicName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  TextSpan(
                                      text: '  ${companion.ageYears}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w400)),
                                ],
                              ),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  height: 1.1),
                            ),
                          ),
                          IconButton.filledTonal(
                            key: const Key('card-info-button'),
                            tooltip: 'View profile',
                            style: IconButton.styleFrom(
                                backgroundColor: Colors.white24,
                                foregroundColor: Colors.white),
                            onPressed: widget.onInfo,
                            icon: const Icon(Icons.info_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _Point(
                          icon: Icons.place_outlined,
                          text: '${companion.area}, ${companion.city}',
                          plain: true),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Point(
                              icon: Icons.payments_outlined,
                              text:
                                  '${formatMinor(companion.hourlyRateMinor, companion.currency)} / hour',
                              strong: true),
                          if (companion.languages.isNotEmpty)
                            _Point(
                                icon: Icons.translate,
                                text: companion.languages.join(', ')),
                          for (final activity in activities)
                            _Point(
                                icon: Icons.interests_outlined, text: activity),
                          _Point(
                            icon: verified
                                ? Icons.verified
                                : Icons.shield_outlined,
                            text: verified
                                ? 'Age & ID verified'
                                : 'Age & ID not verified',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(
      {required this.icon,
      required this.text,
      this.strong = false,
      this.plain = false});

  final IconData icon;
  final String text;
  final bool strong;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500),
          ),
        ),
      ],
    );
    if (plain) return label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: strong ? const Color(0xB30E6E67) : Colors.white24,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white38),
      ),
      child: label,
    );
  }
}
