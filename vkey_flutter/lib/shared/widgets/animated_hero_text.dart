import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AnimatedHeroText extends StatefulWidget {
  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final List<Color> colors;
  final Duration animationDuration;

  const AnimatedHeroText({
    super.key,
    required this.text,
    this.fontSize = 24,
    this.fontWeight = FontWeight.bold,
    this.colors = const [
      Colors.white,
      Colors.blueAccent,
      Colors.purpleAccent,
      Colors.cyanAccent,
      Colors.pinkAccent,
    ],
    this.animationDuration = const Duration(seconds: 4),
  });

  @override
  State<AnimatedHeroText> createState() => _AnimatedHeroTextState();
}

class _AnimatedHeroTextState extends State<AnimatedHeroText> {
  int _colorIndex = 0;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.animationDuration, (timer) {
      if (mounted) {
        setState(() {
          _colorIndex = (_colorIndex + 1) % widget.colors.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedDefaultTextStyle(
      duration: widget.animationDuration,
      curve: Curves.easeInOut,
      style: GoogleFonts.plusJakartaSans(
        fontSize: widget.fontSize,
        fontWeight: widget.fontWeight,
        color: widget.colors[_colorIndex],
        letterSpacing: -0.5,
        height: 1.2,
      ),
      child: Text(widget.text, textAlign: TextAlign.center),
    );
  }
}
