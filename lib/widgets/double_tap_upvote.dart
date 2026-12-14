import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Lets the user upvote by double tapping [child], like double tapping a
/// photo on Instagram. A small upvote arrow pops up in the middle and fades
/// away. A single tap still reaches the widgets around [child] (the post
/// card opens Post Detail), only a little later because Flutter waits to
/// see whether a second tap follows.
class DoubleTapUpvote extends StatefulWidget {
  const DoubleTapUpvote({
    super.key,
    required this.onDoubleTap,
    required this.child,
  });

  final VoidCallback onDoubleTap;
  final Widget child;

  @override
  State<DoubleTapUpvote> createState() => _DoubleTapUpvoteState();
}

class _DoubleTapUpvoteState extends State<DoubleTapUpvote>
    with SingleTickerProviderStateMixin {
  /// Created on the first double tap, so cards that are never double
  /// tapped do not keep an animation around.
  AnimationController? _controller;

  void _handleDoubleTap() {
    HapticFeedback.lightImpact();
    widget.onDoubleTap();
    if (MediaQuery.of(context).disableAnimations) return;
    final AnimationController controller = _controller ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    setState(() {});
    controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _controller;
    return Stack(
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: _handleDoubleTap,
          child: widget.child,
        ),
        if (controller != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(child: _UpvoteBurst(animation: controller)),
            ),
          ),
      ],
    );
  }
}

/// The arrow that pops in, floats up a little and fades out.
class _UpvoteBurst extends StatelessWidget {
  const _UpvoteBurst({required this.animation});

  final Animation<double> animation;

  static final Animatable<double> _scale =
      TweenSequence<double>(<TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 0.4,
            end: 1.15,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 30,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 1.15,
            end: 1,
          ).chain(CurveTween(curve: Curves.easeInOut)),
          weight: 15,
        ),
        TweenSequenceItem<double>(tween: ConstantTween<double>(1), weight: 55),
      ]);

  static final Animatable<double> _opacity =
      TweenSequence<double>(<TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0, end: 1),
          weight: 15,
        ),
        TweenSequenceItem<double>(tween: ConstantTween<double>(1), weight: 50),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1, end: 0),
          weight: 35,
        ),
      ]);

  static final Animatable<double> _lift = Tween<double>(
    begin: 0,
    end: -18,
  ).chain(CurveTween(curve: const Interval(0.6, 1, curve: Curves.easeIn)));

  @override
  Widget build(BuildContext context) {
    final Color color = context.palette.upvote;
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        if (animation.isDismissed || animation.isCompleted) {
          return const SizedBox.shrink();
        }
        return Transform.translate(
          offset: Offset(0, _lift.evaluate(animation)),
          child: Transform.scale(
            scale: _scale.evaluate(animation),
            child: Opacity(opacity: _opacity.evaluate(animation), child: child),
          ),
        );
      },
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_upward_rounded,
          color: Colors.white,
          size: 36,
        ),
      ),
    );
  }
}
