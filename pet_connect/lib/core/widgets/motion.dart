import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// All motion of the app. Everything plays once and stays still when the
// phone is set to reduce motion.

bool _still(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// A very short vibration for taps.
void tapFeedback() => HapticFeedback.selectionClick();

/// Lists bounce softly at the ends, on every platform.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

/// Shrinks a little under the finger and springs back.
/// It only watches the touch, so the button inside keeps working as normal.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, this.enabled = true, this.scale = 0.96});

  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  Offset _start = Offset.zero;

  void _set(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final small = _down && widget.enabled && !_still(context);
    return Listener(
      onPointerDown: (e) {
        _start = e.position;
        _set(true);
      },
      // The finger is scrolling, not pressing.
      onPointerMove: (e) {
        if ((e.position - _start).distance > kTouchSlop) _set(false);
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: small ? widget.scale : 1,
        duration: Duration(milliseconds: small ? 110 : 380),
        curve: small ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Plays [builder] once from 0 to 1. [delay] is the place in a row of items.
class _Once extends StatefulWidget {
  const _Once({super.key, required this.delay, required this.ms, required this.builder, required this.child});

  final int delay;
  final int ms;
  final Widget Function(double t, Widget child) builder;
  final Widget child;

  @override
  State<_Once> createState() => _OnceState();
}

class _OnceState extends State<_Once> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _progress;

  @override
  void initState() {
    super.initState();
    final wait = 55 * widget.delay.clamp(0, 8);
    final total = wait + widget.ms;
    _controller = AnimationController(vsync: this, duration: Duration(milliseconds: total));
    _progress = CurvedAnimation(parent: _controller, curve: Interval(wait / total, 1));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _progress,
        child: widget.child,
        builder: (_, child) => widget.builder(_progress.value, child!),
      );
}

/// Content fades in and settles upwards.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) => _Once(
        delay: delay,
        ms: 420,
        builder: (t, child) => Opacity(
          opacity: Curves.easeOut.transform(t),
          child: Transform.translate(offset: Offset(0, 22 * (1 - Curves.easeOutBack.transform(t))), child: child),
        ),
        child: child,
      );
}

/// Small things (icons, doodles) grow in with a bounce.
/// Give a new [key] to play it again.
class Pop extends StatelessWidget {
  const Pop({super.key, required this.child, this.delay = 0, this.from = 0});

  final Widget child;
  final int delay;

  /// Size at the start: 0 is nothing, 1 is full size.
  final double from;

  @override
  Widget build(BuildContext context) => _Once(
        delay: delay,
        ms: 520,
        builder: (t, child) =>
            Transform.scale(scale: from + (1 - from) * const ElasticOutCurve(0.7).transform(t), child: child),
        child: child,
      );
}

/// Peeks up from behind the thing below it. A tap makes it hop again.
class PeekUp extends StatefulWidget {
  const PeekUp({super.key, required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  State<PeekUp> createState() => _PeekUpState();
}

class _PeekUpState extends State<PeekUp> {
  int _plays = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
        excludeFromSemantics: true,
        onTap: () {
          tapFeedback();
          setState(() => _plays++);
        },
        child: ClipRect(
          child: _Once(
            key: ValueKey(_plays),
            delay: _plays == 0 ? 3 : 0,
            ms: 700,
            builder: (t, child) {
              // The first time from fully hidden, later only a short duck.
              final hidden = _plays == 0 ? widget.height : widget.height * 0.35;
              // Never above its place: the drawing has no bottom edge to show.
              final y = hidden * (1 - const ElasticOutCurve(0.8).transform(t));
              return Transform.translate(offset: Offset(0, y < 0 ? 0 : y), child: child);
            },
            child: widget.child,
          ),
        ),
      );
}
