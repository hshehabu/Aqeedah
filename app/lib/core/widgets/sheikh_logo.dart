import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// The Sheikh's emblem on its own white background.
class SheikhLogo extends StatelessWidget {
  const SheikhLogo({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(size / 3)),
    clipBehavior: Clip.antiAlias,
    child: Image.asset(ContentConfig.logoAsset, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
  );
}
