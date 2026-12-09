import 'package:flutter/material.dart';

import '../../app/colors.dart';

/// Round avatar with a letter ("S" for Sarah), like the customer lists.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.size = 40, this.color});

  final String name;
  final double size;
  final Color? color;

  static const _palette = [AppColors.lavender, Color(0xFFFFD9C4), AppColors.blush];

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final bg = color ?? _palette[name.length % _palette.length];
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: bg,
      child: Text(
        letter,
        style: TextStyle(color: AppColors.on(bg), fontWeight: FontWeight.w600, fontSize: size * 0.4),
      ),
    );
  }
}
