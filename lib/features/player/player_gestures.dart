import 'package:material_ui/material_ui.dart';

class PlayerGestureArea extends StatefulWidget {
  const PlayerGestureArea({
    required this.child,
    required this.onTap,
    required this.onDoubleTapSeek,
    this.doubleTapStep = const Duration(seconds: 10),
    super.key,
  });

  final Widget child;
  final VoidCallback onTap;
  final ValueChanged<Duration> onDoubleTapSeek;
  final Duration doubleTapStep;

  @override
  State<PlayerGestureArea> createState() => _PlayerGestureAreaState();
}

class _PlayerGestureAreaState extends State<PlayerGestureArea> {
  double _doubleTapX = 0;
  double _width = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onDoubleTapDown: (details) {
            _doubleTapX = details.localPosition.dx;
          },
          onDoubleTap: () {
            final backwards = _width > 0 && _doubleTapX < _width / 3;
            final magnitude = widget.doubleTapStep.inMilliseconds;
            widget.onDoubleTapSeek(
              Duration(milliseconds: backwards ? -magnitude : magnitude),
            );
          },
          child: widget.child,
        );
      },
    );
  }
}
