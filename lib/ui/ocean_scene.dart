import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/tiers.dart';

class OceanScene extends StatefulWidget {
  final int depthMeters;
  final Widget child;

  const OceanScene({
    super.key,
    required this.depthMeters,
    required this.child,
  });

  @override
  State<OceanScene> createState() => _OceanSceneState();
}

class _OceanSceneState extends State<OceanScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zone = OceanZone.forDepth(widget.depthMeters);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [zone.topColor, zone.bottomColor],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (zone.farAsset != null)
            Opacity(
              opacity: 0.35,
              child: Image.asset(
                zone.farAsset!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
              ),
            ),
          if (zone.midAsset != null)
            Opacity(
              opacity: 0.45,
              child: Image.asset(
                zone.midAsset!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.none,
              ),
            ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                return Stack(
                  children: [
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.15,
                      phase: 0.1,
                      asset: 'assets/art/effects/bubble_08.png',
                      size: 16,
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.82,
                      phase: 0.45,
                      asset: 'assets/art/effects/bubble_12.png',
                      size: 22,
                    ),
                    _BubbleFloat(
                      progress: t,
                      xFraction: 0.48,
                      phase: 0.72,
                      asset: 'assets/art/effects/bubble_06.png',
                      size: 12,
                    ),
                    _CreatureDrift(
                      progress: t,
                      yFraction: 0.22,
                      asset: widget.depthMeters >= 2000
                          ? 'assets/art/creatures/jelly_blue.png'
                          : 'assets/art/creatures/fish_clown.png',
                      size: 42,
                    ),
                    _CreatureDrift(
                      progress: (t + 0.5) % 1.0,
                      yFraction: 0.72,
                      reverse: true,
                      asset: widget.depthMeters >= 3700
                          ? 'assets/art/creatures/jelly_violet.png'
                          : 'assets/art/creatures/fish_tang.png',
                      size: 46,
                    ),
                  ],
                );
              },
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _BubbleFloat extends StatelessWidget {
  final double progress;
  final double xFraction;
  final double phase;
  final String asset;
  final double size;

  const _BubbleFloat({
    required this.progress,
    required this.xFraction,
    required this.phase,
    required this.asset,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final p = (progress + phase) % 1.0;
    final screen = MediaQuery.sizeOf(context);
    final y = screen.height * (1.05 - p * 1.15);
    final x = screen.width * xFraction + math.sin(p * math.pi * 4) * 10;

    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: 0.55,
        child: Image.asset(
          asset,
          width: size,
          height: size,
          filterQuality: FilterQuality.none,
        ),
      ),
    );
  }
}

class _CreatureDrift extends StatelessWidget {
  final double progress;
  final double yFraction;
  final String asset;
  final double size;
  final bool reverse;

  const _CreatureDrift({
    required this.progress,
    required this.yFraction,
    required this.asset,
    required this.size,
    this.reverse = false,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final x = reverse
        ? screen.width * (1.1 - progress * 1.25)
        : screen.width * (-0.15 + progress * 1.25);
    final y = screen.height * yFraction + math.sin(progress * math.pi * 2) * 14;

    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: 0.65,
        child: Transform.flip(
          flipX: reverse,
          child: Image.asset(
            asset,
            width: size,
            height: size,
            filterQuality: FilterQuality.none,
          ),
        ),
      ),
    );
  }
}
