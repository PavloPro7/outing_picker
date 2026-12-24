import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/wheel.dart';

/// A wheel that chooses between [labels] with equal chance.
///
/// The choice is made by [spinIndex] before the animation starts; the
/// animation only shows it. Call [PickWheelState.spin] through a key.
class PickWheel extends StatefulWidget {
  const PickWheel({
    super.key,
    required this.labels,
    required this.onLanded,
    this.random,
    this.duration = const Duration(milliseconds: 3600),
  });

  final List<String> labels;

  /// Called with the index of the chosen label when the wheel stops.
  final ValueChanged<int> onLanded;
  final Random? random;
  final Duration duration;

  @override
  State<PickWheel> createState() => PickWheelState();
}

class PickWheelState extends State<PickWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Random _random = widget.random ?? Random();
  double _fromTurns = 0;
  double _toTurns = 0;

  bool get isSpinning => _controller.isAnimating;

  /// Starts a spin. Does nothing while the wheel is already turning.
  void spin() {
    if (isSpinning || widget.labels.isEmpty) return;
    final index = spinIndex(widget.labels.length, _random);
    setState(() {
      _fromTurns = _toTurns % 1;
      _toTurns = restingTurns(index: index, count: widget.labels.length);
    });
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller.duration = reduceMotion
        ? const Duration(milliseconds: 200)
        : widget.duration;
    _controller.forward(from: 0).whenComplete(() {
      if (mounted) widget.onLanded(index);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Neighbouring slices must be easy to tell apart.
    final colors = [
      scheme.primary,
      scheme.primaryContainer,
      scheme.tertiary,
      scheme.tertiaryContainer,
    ];
    final inks = [
      scheme.onPrimary,
      scheme.onPrimaryContainer,
      scheme.onTertiary,
      scheme.onTertiaryContainer,
    ];
    final textStyle = Theme.of(context).textTheme.titleSmall!
        .copyWith(fontWeight: FontWeight.w700);
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = Curves.easeOutQuart.transform(_controller.value);
                return CustomPaint(
                  size: Size.infinite,
                  painter: _WheelPainter(
                    turns: _fromTurns + (_toTurns - _fromTurns) * t,
                    labels: widget.labels,
                    colors: colors,
                    inks: inks,
                    rim: scheme.outline,
                    textStyle: textStyle,
                  ),
                );
              },
            ),
          ),
          // The pointer: the slice under it wins. Its outline keeps it
          // visible on a slice of any colour.
          CustomPaint(
            size: const Size(30, 28),
            painter: _PointerPainter(
              fill: scheme.onSurface,
              outline: scheme.surface,
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.turns,
    required this.labels,
    required this.colors,
    required this.inks,
    required this.rim,
    required this.textStyle,
  });

  /// How far the wheel is turned clockwise, in whole turns.
  final double turns;
  final List<String> labels;
  final List<Color> colors;
  final List<Color> inks;
  final Color rim;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final count = labels.length;
    if (count == 0) return;
    final sweep = 2 * pi / count;
    final rotation = turns * 2 * pi;

    for (var i = 0; i < count; i++) {
      // Slice 0 starts at the top; slices run clockwise.
      final start = -pi / 2 + i * sweep + rotation;
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()..color = colors[i % colors.length],
      );
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = rim,
      );

      // The label rides in the middle of its slice but stays upright, so
      // it can be read wherever the slice is.
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: textStyle.copyWith(color: inks[i % inks.length]),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 3,
        ellipsis: '…',
        textAlign: TextAlign.center,
      )..layout(maxWidth: radius * 0.72);
      final middle = start + sweep / 2;
      final at = center + Offset(cos(middle), sin(middle)) * (radius * 0.58);
      painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
      painter.dispose();
    }

    canvas.drawCircle(center, radius * 0.1, Paint()..color = rim);
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.turns != turns ||
      old.labels != labels ||
      old.colors != colors ||
      old.textStyle != textStyle;
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.fill, required this.outline});

  final Color fill;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final triangle = Path()
      ..moveTo(2, 2)
      ..lineTo(size.width - 2, 2)
      ..lineTo(size.width / 2, size.height - 2)
      ..close();
    canvas.drawPath(triangle, Paint()..color = fill);
    canvas.drawPath(
      triangle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = outline,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.fill != fill || old.outline != outline;
}
