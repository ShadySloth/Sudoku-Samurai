import 'package:flutter/material.dart';

class NumberPad extends StatefulWidget {
  final ValueChanged<int> onNumberSelected;

  const NumberPad({super.key, required this.onNumberSelected});

  @override
  State<NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<NumberPad> {
  static const _padHeight = 64.0;
  static const _previewWidth = 44.0;
  static const _previewHeight = 58.0;

  int? _pressedNumber;

  void _setPressedNumber(int? number) {
    if (_pressedNumber == number) return;
    setState(() {
      _pressedNumber = number;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: _padHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final keyWidth = constraints.maxWidth / 9;
          final centeredPreviewLeft = _pressedNumber == null
              ? 0.0
              : (_pressedNumber! - 1) * keyWidth +
                    (keyWidth - _previewWidth) / 2;
          final previewLeft = centeredPreviewLeft
              .clamp(
                0.0,
                (constraints.maxWidth - _previewWidth).clamp(
                  0.0,
                  double.infinity,
                ),
              )
              .toDouble();

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: List.generate(9, (index) {
                  final number = index + 1;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => _setPressedNumber(number),
                      onTapUp: (_) => _setPressedNumber(null),
                      onTapCancel: () => _setPressedNumber(null),
                      onTap: () => widget.onNumberSelected(number),
                      child: Semantics(
                        button: true,
                        label: 'Enter $number',
                        child: Center(
                          child: Transform.translate(
                            offset: const Offset(0, -12),
                            child: Text(
                              '$number',
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 25,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (_pressedNumber case final number?)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 90),
                  curve: Curves.easeOut,
                  left: previewLeft,
                  top: -_previewHeight + 4,
                  width: _previewWidth,
                  height: _previewHeight,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOutBack,
                      tween: Tween(begin: 0.7, end: 1),
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: _NumberPreview(
                        number: number,
                        color: colorScheme.primary,
                        textColor: colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NumberPreview extends StatelessWidget {
  const _NumberPreview({
    required this.number,
    required this.color,
    required this.textColor,
  });

  final int number;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          bottom: -3,
          child: Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
        Container(
          width: 40,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
              bottom: Radius.circular(18),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            '$number',
            style: TextStyle(
              color: textColor,
              fontSize: 30,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ),
      ],
    );
  }
}
