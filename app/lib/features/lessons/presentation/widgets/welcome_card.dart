import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Before the first lesson, in the place of the kitab to go on with: what to do here.
class WelcomeCard extends StatelessWidget {
  const WelcomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: p.hero, borderRadius: BorderRadius.circular(AppPalette.cardRadius)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.welcome,
              style: TextStyle(fontSize: 18, height: 26 / 18, fontWeight: FontWeight.w600, color: p.onHero),
            ),
            const SizedBox(height: 2),
            Text(
              t.welcomeHint,
              style: TextStyle(fontSize: 15, height: 23 / 15, color: p.onHeroMuted),
            ),
          ],
        ),
      ),
    );
  }
}
