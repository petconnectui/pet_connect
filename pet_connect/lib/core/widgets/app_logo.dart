import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/colors.dart';
import '../../app/theme.dart';
import 'playful.dart';

/// PetConnect mark: the paw mark inside a soft rounded square.
/// Set [showName] for the wordmark. Put your own logo at assets/images/app_logo.png.
class AppLogo extends StatelessWidget {
  const AppLogo(
      {super.key, this.size = 48, this.showName = false, this.nameSize = 20, this.light = false, this.onTint = false});

  final double size;
  final bool showName;
  final double nameSize;

  /// White wordmark for dark backgrounds.
  final bool light;

  /// White tile behind the mark, for lavender or orange backgrounds.
  final bool onTint;

  @override
  Widget build(BuildContext context) {
    final drawn = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: light || onTint ? Colors.white : const Color(0xFFFFE6D8),
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      padding: EdgeInsets.all(size * 0.14),
      child: SvgPicture.asset('assets/pet_connector/branding/pet_connector_mark.svg', excludeFromSemantics: true),
    );

    final tile = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: AppAsset('app_logo.png', width: size, height: size, fit: BoxFit.cover, fallback: drawn),
    );

    if (!showName) return tile;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tile,
        SizedBox(width: size * 0.28),
        Flexible(
            child: Text(
          'PetConnect',
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: AppTheme.titleFont,
            fontSize: nameSize,
            fontWeight: FontWeight.w700,
            color: light ? Colors.white : AppColors.text,
          ),
        )),
      ],
    );
  }
}
