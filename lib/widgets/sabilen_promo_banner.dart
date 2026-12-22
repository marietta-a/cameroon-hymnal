import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Animated promo banner for Sabilen. Slides in on first show, has a moving
/// gradient, floating sparkles, a pulsing call-to-action and a swapping
/// tagline. Can be dismissed for the session.
class SabilenPromoBanner extends StatefulWidget {
  const SabilenPromoBanner({super.key});

  static final Uri url = Uri.parse('https://sabilen.vercel.app/');

  @override
  State<SabilenPromoBanner> createState() => _SabilenPromoBannerState();
}

class _SabilenPromoBannerState extends State<SabilenPromoBanner> with TickerProviderStateMixin {
  late final AnimationController _entrance =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  static const _taglines = ['Fun 3D simulations kids can explore', 'Learning by doing, made for Cameroon\'s classrooms', 'Safe, hands-on DIY workshops', 'See it. Make it.'];
  int _taglineIndex = 0;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _cycleTagline();
  }

  Future<void> _cycleTagline() async {
    while (mounted && !_dismissed) {
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      if (!mounted) return;
      setState(() => _taglineIndex = (_taglineIndex + 1) % _taglines.length);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _loop.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    await launchUrl(SabilenPromoBanner.url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _entrance, curve: Curves.easeOutBack);
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: _dismissed
          ? const SizedBox(width: double.infinity)
          : SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, -0.6), end: Offset.zero).animate(curved),
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _entrance, curve: Curves.easeIn),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: _card(context),
                ),
              ),
            ),
    );
  }

  Widget _card(BuildContext context) {
    return AnimatedBuilder(
      animation: _loop,
      builder: (context, child) {
        final t = _loop.value;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * t, -1),
              end: Alignment(1 + 2 * t, 1),
              colors: const [Color(0xFFB83B3B), Color(0xFFC2593F), Color(0xFFE8955A), Color(0xFFB83B3B)],
              tileMode: TileMode.mirror,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFC2593F).withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _SparklePainter(t))),
                child!,
              ],
            ),
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _loop,
                  builder: (_, __) => Transform.rotate(
                    angle: math.sin(_loop.value * 2 * math.pi) * 0.25,
                    child: const Icon(Icons.child_care, color: Colors.white, size: 32),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _loop,
                        builder: (_, __) => ShaderMask(
                          shaderCallback: (rect) {
                            final x = _loop.value * 3 - 1;
                            return LinearGradient(
                              begin: Alignment(x - 0.5, 0),
                              end: Alignment(x + 0.5, 0),
                              colors: const [Colors.white, Color(0xFFFFF59D), Colors.white],
                            ).createShader(rect);
                          },
                          blendMode: BlendMode.srcIn,
                          child: const Text(
                            'SIMULATED LEARNING FOR KIDS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'with Sabilen',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder: (c, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(a),
                            child: c,
                          ),
                        ),
                        child: Text(
                          _taglines[_taglineIndex],
                          key: ValueKey(_taglineIndex),
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                ScaleTransition(
                  scale: Tween<double>(begin: 1.0, end: 1.08)
                      .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                  child: ElevatedButton(
                    onPressed: _open,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFC2593F),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text('Try it', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                  onPressed: () => setState(() => _dismissed = true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 9;
    for (var i = 0; i < count; i++) {
      final phase = (t + i / count) % 1.0;
      final x = size.width * ((i * 0.37 + 0.1) % 1.0);
      final y = size.height * (1.1 - phase * 1.3);
      final twinkle = math.sin(phase * math.pi);
      final paint = Paint()..color = Colors.white.withValues(alpha: 0.55 * twinkle);
      canvas.drawCircle(Offset(x, y), 1.5 + 2.5 * twinkle, paint);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}
