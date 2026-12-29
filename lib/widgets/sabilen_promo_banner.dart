import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Playful, tappable promo banner for Sabi Len (simulated learning for kids).
///
/// - Slides in on first show over a drifting terracotta gradient with sparkles.
/// - A bouncing emoji bubble and a feature line rotate through Sabi Len's
///   features, with progress dots.
/// - Tapping squishes the card, bursts confetti from the tap point, then opens
///   the site. Can be dismissed for the session.
class SabilenPromoBanner extends StatefulWidget {
  const SabilenPromoBanner({super.key});

  static final Uri url = Uri.parse('https://sabilen.akumbom.com/');

  @override
  State<SabilenPromoBanner> createState() => _SabilenPromoBannerState();
}

class _Feature {
  const _Feature(this.emoji, this.text, this.bubble);
  final String emoji;
  final String text;
  final Color bubble;
}

const _features = [
  _Feature('🧩', '80 interactive lessons for Primary Classes', Color(0xFF42A5F5)),
  _Feature('🔊', 'Spoken audio & visual guides', Color(0xFFAB47BC)),
  _Feature('🧶', 'DIY crafts for kids', Color(0xFFEC407A)),
  _Feature('🌱', 'Simulated learning experiences - See it, make it', Color(0xFF7CB342)),
  _Feature('📴', 'Works offline: no data? No problem!', Color(0xFF26A69A)),
  _Feature('🎒', 'No costly kits: just tap and play', Color(0xFFFFB300)),
];

class _SabilenPromoBannerState extends State<SabilenPromoBanner> with TickerProviderStateMixin {
  late final AnimationController _entrance =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final AnimationController _bounce =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  late final AnimationController _burst =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  Timer? _ticker;
  int _index = 0;
  bool _pressed = false;
  bool _dismissed = false;
  Offset _burstOrigin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted) setState(() => _index = (_index + 1) % _features.length);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _entrance.dispose();
    _loop.dispose();
    _bounce.dispose();
    _burst.dispose();
    super.dispose();
  }

  Future<void> _celebrateAndOpen([Offset? origin]) async {
    if (origin != null) _burstOrigin = origin;
    _burst.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 380));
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
                  child: Semantics(
                    button: true,
                    label: 'Sabi Len: simulated learning for kids. Tap to open.',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => setState(() {
                        _pressed = true;
                        _burstOrigin = d.localPosition;
                      }),
                      onTapCancel: () => setState(() => _pressed = false),
                      onTapUp: (_) {
                        setState(() => _pressed = false);
                        _celebrateAndOpen();
                      },
                      child: AnimatedScale(
                        scale: _pressed ? 0.95 : 1.0,
                        duration: const Duration(milliseconds: 120),
                        curve: Curves.easeOut,
                        child: _card(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _card() {
    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _burst]),
      builder: (context, child) {
        final t = _loop.value;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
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
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _SparklePainter(t))),
                child!,
                if (_burst.isAnimating)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _ConfettiPainter(_burst.value, _burstOrigin)),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          children: [
            _emojiBubble(),
            const SizedBox(width: 12),
            Expanded(child: _texts()),
            _playButton(),
            IconButton(
              tooltip: 'Dismiss',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, color: Colors.white70, size: 18),
              onPressed: () {
                _ticker?.cancel();
                setState(() => _dismissed = true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _emojiBubble() {
    final feature = _features[_index];
    return AnimatedBuilder(
      animation: _bounce,
      builder: (_, child) {
        final v = Curves.easeInOut.transform(_bounce.value);
        return Transform.translate(
          offset: Offset(0, -4 * v),
          child: Transform.rotate(angle: (v - 0.5) * 0.2, child: child),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: feature.bubble,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))],
        ),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (c, a) => ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
            child: c,
          ),
          child: Text(feature.emoji, key: ValueKey(_index), style: const TextStyle(fontSize: 26)),
        ),
      ),
    );
  }

  Widget _texts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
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
            'KIDS LEARN IN 3D',
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 0.6),
          ),
        ),
        const Text(
          'Sabi Len · Ages 4–18 · See it. Make it.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.centerLeft,
            children: [...previous, ?current],
          ),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero).animate(a),
              child: c,
            ),
          ),
          child: Text(
            _features[_index].text,
            key: ValueKey(_index),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: List.generate(_features.length, (i) {
            final active = i == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(right: 4),
              width: active ? 14 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: active ? Colors.white : Colors.white38,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _playButton() {
    return AnimatedBuilder(
      animation: _bounce,
      builder: (_, child) => Transform.scale(
        scale: 1 + 0.07 * Curves.easeInOut.transform(_bounce.value),
        child: child,
      ),
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: _celebrateAndOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Learn',
                  style: TextStyle(color: Color(0xFFC2593F), fontWeight: FontWeight.w800, fontSize: 14),
                ),
                AnimatedBuilder(
                  animation: _bounce,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(3 * _bounce.value, 0),
                    child: child,
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFC2593F), size: 20),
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

/// Short burst of colourful confetti flying out from [origin].
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.origin);
  final double progress;
  final Offset origin;

  static const _colors = [
    Color(0xFFFFF59D),
    Color(0xFF7CB342),
    Color(0xFF42A5F5),
    Color(0xFFEC407A),
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const count = 22;
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = 1 - progress;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * 2 * math.pi + (i.isEven ? 0.2 : -0.1);
      final dist = (40 + (i % 5) * 14) * eased;
      final gravity = 30 * progress * progress;
      final pos = origin + Offset(math.cos(angle) * dist, math.sin(angle) * dist + gravity);
      final paint = Paint()..color = _colors[i % _colors.length].withValues(alpha: fade);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(progress * 6 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -1.5, 6, 3), const Radius.circular(1)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress || old.origin != origin;
}
