import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// サイバー・ネオン風のグリッド背景を描画するCustomPainter
class NeonGridBackground extends StatefulWidget {
  const NeonGridBackground({
    super.key,
    required this.accentColor,
    this.isFever = false,
    this.child,
  });

  final Color accentColor;
  final bool isFever;
  final Widget? child;

  @override
  State<NeonGridBackground> createState() => _NeonGridBackgroundState();
}

class _NeonGridBackgroundState extends State<NeonGridBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _NeonGridPainter(
                  progress: _controller.value,
                  accentColor: widget.accentColor,
                  isFever: widget.isFever,
                ),
              );
            },
          ),
        ),
        if (widget.child != null) Positioned.fill(child: widget.child!),
      ],
    );
  }
}

class _NeonGridPainter extends CustomPainter {
  _NeonGridPainter({
    required this.progress,
    required this.accentColor,
    required this.isFever,
  });

  final double progress;
  final Color accentColor;
  final bool isFever;

  @override
  void paint(Canvas canvas, Size size) {
    const baseBg = Color(0xFF070913);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = baseBg,
    );

    // 上部と下部のネオン環境光
    final topGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.75),
        radius: 1.0,
        colors: [
          accentColor.withValues(alpha: isFever ? 0.28 : 0.14),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topGlow);

    if (isFever) {
      final feverGlow = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.4),
          radius: 0.9,
          colors: [
            const Color(0xFFFF2E93).withValues(alpha: 0.22),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, feverGlow);
    }

    // スクロールするサイバーグリッド
    const cell = 44.0;
    final shift = progress * cell;
    final linePaint = Paint()
      ..color = accentColor.withValues(alpha: isFever ? 0.11 : 0.055)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = -cell + shift; y <= size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(_NeonGridPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isFever != isFever;
  }
}

/// 正解時のパーティクル（火花）1粒のデータ
class BurstParticle {
  BurstParticle({
    required this.origin,
    required this.angle,
    required this.speed,
    required this.radius,
    required this.color,
    required this.createdAtMs,
  });

  final Offset origin;
  final double angle;
  final double speed;
  final double radius;
  final Color color;
  final int createdAtMs;
}

/// 弾け飛ぶパーティクルを描画するCustomPainter
class ParticleBurstPainter extends CustomPainter {
  ParticleBurstPainter({
    required this.particles,
    required this.nowMs,
  });

  final List<BurstParticle> particles;
  final int nowMs;

  static const int lifeMs = 520;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final elapsed = nowMs - p.createdAtMs;
      if (elapsed < 0 || elapsed > lifeMs) continue;
      final t = elapsed / lifeMs;
      final eased = 1 - pow(1 - t, 3);
      final dist = p.speed * eased;
      final pos = Offset(
        p.origin.dx + cos(p.angle) * dist,
        p.origin.dy + sin(p.angle) * dist + 28 * t * t,
      );
      final alpha = (1.0 - t).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = p.color.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(pos, p.radius * (1.0 - t * 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(ParticleBurstPainter oldDelegate) =>
      particles.isNotEmpty || oldDelegate.particles.isNotEmpty;
}

/// タップ位置から弾け飛ぶフローティングスコア（+100 / FEVER ×2! / -3.0s）
class FloatingPopupData {
  FloatingPopupData({
    required this.id,
    required this.origin,
    required this.text,
    this.subText,
    required this.color,
    required this.createdAtMs,
    this.isBig = false,
  });

  final int id;
  final Offset origin;
  final String text;
  final String? subText;
  final Color color;
  final int createdAtMs;
  final bool isBig;
}

/// 画面シェイク用ラッパー
class ShakeContainer extends StatelessWidget {
  const ShakeContainer({
    super.key,
    required this.animation,
    required this.intensity,
    required this.child,
  });

  final Animation<double> animation;
  final double intensity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        if (t <= 0 || t >= 1) return child!;
        final decay = 1.0 - t;
        final dx = sin(t * pi * 6) * intensity * decay;
        final dy = cos(t * pi * 5) * intensity * 0.5 * decay;
        return Transform.translate(
          offset: Offset(dx, dy),
          child: child,
        );
      },
      child: child,
    );
  }
}
