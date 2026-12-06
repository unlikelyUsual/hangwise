import 'package:flutter/material.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/features/discover/companion_swipe_card.dart';

enum SwipeDirection { left, right }

/// A Tinder-style card stack. The top card follows the finger, tilts, and shows
/// LIKE or PASS stamps. Releasing past the threshold flies the card off and
/// reports the direction. Buttons call [SwipeDeckState.swipe] to do the same.
class SwipeDeck extends StatefulWidget {
  const SwipeDeck(
      {super.key,
      required this.companions,
      required this.onSwiped,
      required this.onInfo});

  final List<Companion> companions;
  final void Function(Companion companion, SwipeDirection direction) onSwiped;
  final void Function(Companion companion) onInfo;

  @override
  State<SwipeDeck> createState() => SwipeDeckState();
}

class SwipeDeckState extends State<SwipeDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));
  Offset _drag = Offset.zero;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  SwipeDirection? _commit;
  bool _animating = false;
  double _width = 360;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() => _drag = Offset.lerp(
          _from, _to, Curves.easeOutCubic.transform(_controller.value))!);
    });
    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      final direction = _commit;
      _commit = null;
      _animating = false;
      if (direction != null && widget.companions.isNotEmpty) {
        final top = widget.companions.first;
        setState(() => _drag = Offset.zero);
        widget.onSwiped(top, direction);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(Offset target, SwipeDirection? commit) {
    _from = _drag;
    _to = target;
    _commit = commit;
    _animating = true;
    _controller.forward(from: 0);
  }

  /// Fly the top card off to [direction], as if it had been swiped.
  void swipe(SwipeDirection direction) {
    if (_animating || widget.companions.isEmpty) return;
    final sign = direction == SwipeDirection.right ? 1 : -1;
    _animateTo(Offset(sign * _width * 1.4, _drag.dy - 40), direction);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_animating) return;
    setState(() => _drag += details.delta);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_animating) return;
    final velocity = details.velocity.pixelsPerSecond.dx;
    if (_drag.dx > _width * 0.28 || velocity > 900) {
      swipe(SwipeDirection.right);
    } else if (_drag.dx < -_width * 0.28 || velocity < -900) {
      swipe(SwipeDirection.left);
    } else {
      _animateTo(Offset.zero, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.companions.isEmpty) return const SizedBox.shrink();
    final top = widget.companions.first;
    final next = widget.companions.length > 1 ? widget.companions[1] : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        final progress = (_drag.dx.abs() / (_width * 0.5)).clamp(0.0, 1.0);
        final like = (_drag.dx / (_width * 0.28)).clamp(0.0, 1.0);
        final pass = (-_drag.dx / (_width * 0.28)).clamp(0.0, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (next != null)
              Transform.scale(
                scale: 0.94 + 0.06 * progress,
                child: IgnorePointer(
                  child: CompanionSwipeCard(
                      key: ValueKey('back-${next.id}'),
                      companion: next,
                      onInfo: () {}),
                ),
              ),
            GestureDetector(
              key: const Key('swipe-card-top'),
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: Transform.translate(
                offset: _drag,
                child: Transform.rotate(
                  angle: _drag.dx / _width * 0.35,
                  alignment: const Alignment(0, 1.4),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CompanionSwipeCard(
                          key: ValueKey('top-${top.id}'),
                          companion: top,
                          onInfo: () => widget.onInfo(top)),
                      Positioned(
                        top: 44,
                        left: 24,
                        child: Opacity(
                            opacity: like,
                            child: const _Stamp(
                                label: 'LIKE',
                                color: Color(0xFF2EC4A0),
                                angle: -0.35)),
                      ),
                      Positioned(
                        top: 44,
                        right: 24,
                        child: Opacity(
                            opacity: pass,
                            child: const _Stamp(
                                label: 'PASS',
                                color: Color(0xFFE5484D),
                                angle: 0.35)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.label, required this.color, required this.angle});

  final String label;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: angle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              border: Border.all(color: color, width: 4),
              borderRadius: BorderRadius.circular(8)),
          child: Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
        ),
      ),
    );
  }
}
