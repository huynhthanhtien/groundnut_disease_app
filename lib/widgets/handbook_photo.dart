import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class HandbookPhoto extends StatelessWidget {
  const HandbookPhoto(this.photo, {super.key, this.fit = BoxFit.cover});

  final String photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/handbook/$photo.jpg',
      fit: fit,
      width: double.infinity,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.surfaceDim,
        child: Center(
          child: Icon(Icons.eco_outlined, color: AppColors.primary),
        ),
      ),
    );
  }
}
