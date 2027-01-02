import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

/// A frame-rate limited variant of the indeterminate
/// [CircularProgressIndicator].
///
/// The stock indeterminate indicator drives an [AnimationController] at the
/// display refresh rate (~60 Hz). Every frame re-rasterizes the window, so a
/// spinning progress ring alone can add noticeable GPU/uncore power. Stepping
/// a determinate ring from a periodic timer keeps the same "spinning" look
/// while producing far fewer frames (default 30 fps, configurable via [fps]).
///
/// The timer pauses while the subtree is off-screen ([TickerMode]),
/// animations are disabled ([MediaQuery.disableAnimationsOf]), or the app is
/// not resumed, leaving a static ring behind.
class SteppedSpinner extends StatefulWidget {
  const SteppedSpinner({
    super.key,
    this.fps = 30,
    this.diameter = 48.0,
    this.strokeWidth = 4.0,
    this.color,
    this.semanticsLabel,
  });

  final int fps;
  final double diameter;
  final double strokeWidth;
  final Color? color;
  final String? semanticsLabel;

  @override
  State<SteppedSpinner> createState() => _SteppedSpinnerState();
}

class _SteppedSpinnerState extends State<SteppedSpinner>
    with WidgetsBindingObserver {
  static const int _stepsPerTurn = 36;
  Timer? _timer;
  int _step = 0;
  bool _tickerEnabled = true;
  bool _animationsDisabled = false;
  bool _appResumed = true;

  bool get _shouldAnimate =>
      _tickerEnabled && !_animationsDisabled && _appResumed;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? lifecycle = WidgetsBinding.instance.lifecycleState;
    _appResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _animationsDisabled = MediaQuery.disableAnimationsOf(context);
    _syncTimer();
  }

  @override
  void didUpdateWidget(SteppedSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fps != widget.fps) {
      _stopTimer();
      _syncTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _syncTimer() {
    if (_shouldAnimate) {
      _startTimer();
    } else {
      _stopTimer();
    }
  }

  void _startTimer() {
    if (_timer != null) {
      return;
    }
    final int fps = widget.fps <= 0 ? 1 : widget.fps;
    _timer = Timer.periodic(Duration(microseconds: 1000000 ~/ fps), (_) {
      if (mounted) {
        setState(() => _step = (_step + 1) % _stepsPerTurn);
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color = widget.color ?? Theme.of(context).colorScheme.primary;
    final Widget ring = RepaintBoundary(
      child: SizedBox(
        width: widget.diameter,
        height: widget.diameter,
        child: Transform.rotate(
          angle: _step * 2 * 3.141592653589793 / _stepsPerTurn,
          child: CircularProgressIndicator(
            value: 0.75,
            strokeWidth: widget.strokeWidth,
            color: color,
            backgroundColor: color.withValues(alpha: 0.12),
          ),
        ),
      ),
    );
    return Semantics(
      label: widget.semanticsLabel ?? '加载中',
      role: SemanticsRole.loadingSpinner,
      child: ExcludeSemantics(child: ring),
    );
  }
}
