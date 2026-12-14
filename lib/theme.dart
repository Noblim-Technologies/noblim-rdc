import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Identidade visual extraída do site noblim-platform.onrender.com (app.css).
class N {
  static const bg = Color(0xFF12101A);
  static const card = Color(0xFF211B2B);
  static const field = Color(0xFF17131F);
  static const line = Color(0x17FFFFFF);
  static const text = Color(0xFFF7F4FB);
  static const muted = Color(0xFFAAA2B7);
  static const violet = Color(0xFFA69AFF);
  static const label = Color(0xFFB6A9EC);
  static const mint = Color(0xFF4EE39A);
  static const warn = Color(0xFFE3C48A);
  static const danger = Color(0xFFFF9CA8);

  /// Gradiente dos botões primários.
  static const brand = LinearGradient(
    colors: [Color(0xFFB5A9FF), Color(0xFF70DBBD), Color(0xFF4EE39A)],
    stops: [0, .75, 1],
  );

  /// Títulos: Space Grotesk. Corpo: DM Sans.
  static TextStyle head(double s, {double ls = -1.5}) => GoogleFonts.spaceGrotesk(
      fontSize: s, fontWeight: FontWeight.w700, letterSpacing: ls, height: 1.05, color: text);

  static TextStyle body(double s, {Color c = muted, FontWeight w = FontWeight.w400}) =>
      GoogleFonts.dmSans(fontSize: s, color: c, fontWeight: w, height: 1.6);

  /// Rótulos "01 / SEÇÃO": caixa alta, espaçados, violeta.
  static TextStyle tag({Color c = label}) => GoogleFonts.dmSans(
      fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700, color: c);
}

class Ambient extends StatelessWidget {
  const Ambient({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(child: ColoredBox(color: N.bg)),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-.7, -1.1),
                radius: 1.1,
                colors: [Color(0x357355BA), Color(0x007355BA)],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(.95, -.55),
                radius: .9,
                colors: [Color(0x1B25C99B), Color(0x0025C99B)],
              ),
            ),
          ),
        ),
        child,
      ]);
}

class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(22)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x0AFFFFFF), Color(0x03FFFFFF)],
          ),
          border: Border.all(color: N.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 39,
        height: 39,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9B85DC), Color(0xFF60C6BD), Color(0xFF4EE39A)],
            stops: [0, .58, 1],
          ),
          boxShadow: const [BoxShadow(color: Color(0x3B64DBA1), blurRadius: 28)],
        ),
        child: Text('∞', style: N.head(26, ls: 0).copyWith(color: N.field, height: 1.1)),
      );
}

class GradientText extends StatelessWidget {
  const GradientText(this.t, this.style, {super.key});
  final String t;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          colors: [Color(0xFFB8A9FF), Color(0xFF7BD5CF), Color(0xFF5BE29C)],
          stops: [0, .58, 1],
        ).createShader(r),
        child: Text(t, style: style.copyWith(color: Colors.white)),
      );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.t, {super.key});
  final String t;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x10A69AFF),
          border: Border.all(color: const Color(0x44A69AFF)),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Dot(N.mint),
          const SizedBox(width: 9),
          Text(t, style: N.tag()),
        ]),
      );
}

class Dot extends StatelessWidget {
  const Dot(this.color, {super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [BoxShadow(color: color, blurRadius: 10)],
        ),
      );
}

class NButton extends StatelessWidget {
  const NButton(this.label, this.onTap, {super.key, this.primary = true});
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: primary ? N.brand : null,
            color: primary ? null : const Color(0x08FFFFFF),
            border: primary ? null : Border.all(color: N.line),
            borderRadius: radius,
            boxShadow: primary
                ? const [BoxShadow(color: Color(0x1B6DD8A3), blurRadius: 30, offset: Offset(0, 9))]
                : null,
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
              child: Center(
                child: Text(label,
                    style: N.body(13,
                        c: primary ? const Color(0xFF151320) : N.text, w: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NField extends StatelessWidget {
  const NField(this.label, this.controller,
      {super.key, this.obscure = false, this.type});
  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? type;

  static OutlineInputBorder _b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c));

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: N.body(11, c: const Color(0xFFC9C0D1))),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: type,
            autocorrect: false,
            style: N.body(14, c: Colors.white),
            cursorColor: N.violet,
            decoration: InputDecoration(
              filled: true,
              fillColor: N.field,
              contentPadding: const EdgeInsets.all(13),
              border: _b(const Color(0x1CFFFFFF)),
              enabledBorder: _b(const Color(0x1CFFFFFF)),
              focusedBorder: _b(const Color(0xFF9B8BE0)),
            ),
          ),
        ]),
      );
}

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
