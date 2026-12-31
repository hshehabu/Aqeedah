import 'package:flutter/material.dart';

/// Colour tokens in ink blue, in a light, a dark and a sepia ("cream") variant: calm off-white cards on a tinted
/// ground, told apart by their colour alone, without shadows. No white is pure white and no black pure black.
///
/// Widgets read these through `AppPalette.of(context)`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.canvas,
    required this.card,
    required this.tint,
    required this.selected,
    required this.tonal,
    required this.chosen,
    required this.track,
    required this.off,
    required this.icon,
    required this.primary,
    required this.onPrimary,
    required this.title,
    required this.body,
    required this.muted,
    required this.disabled,
    required this.destructive,
    required this.toast,
    required this.onToast,
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.heroTrack,
    required this.heroButton,
    required this.onHeroButton,
  });

  final Brightness brightness;

  /// The ground of every screen, and of quiet boxes inside a card.
  final Color canvas;

  /// Cards, sheets, dialogs, round buttons, and the paper of the kitab.
  final Color card;

  /// Behind the signs of the lessons and the icons of the settings.
  final Color tint;

  /// On a card: the row of the lesson to study, a box to write in.
  final Color selected;

  /// On the ground of a screen: the cards to go on with, quieter buttons, the groove of a switch with two sides.
  final Color tonal;

  /// The side of that switch which is on.
  final Color chosen;

  /// What a progress line still has to go, and thin lines around things.
  final Color track;

  /// The handle of a sheet, the ring of a download.
  final Color off;

  /// Quiet signs: the arrow at the end of a row, those beside the page of a kitab; a switch that is off.
  final Color icon;

  /// Icons, links and progress in the app's colour.
  final Color primary;

  /// What stands on it: the one thing to do is filled with [primary].
  final Color onPrimary;

  final Color title;

  /// Reading text.
  final Color body;

  /// Subtitles and hints.
  final Color muted;
  final Color disabled;
  final Color destructive;
  final Color toast;
  final Color onToast;

  /// The card of the kitab played last, the one strong thing on the home page: what stands on it, and its button.
  final Color hero, onHero, onHeroMuted, heroTrack, heroButton, onHeroButton;

  static const cardRadius = 24.0, sheetRadius = 28.0, rowRadius = 18.0;

  static AppPalette of(BuildContext context) => Theme.of(context).extension<AppPalette>()!;

  static const light = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFEEF1F7),
    card: Color(0xFFFBFCFE),
    tint: Color(0xFFE4EBF5),
    selected: Color(0xFFEBF0F8),
    tonal: Color(0xFFDEE6F2),
    chosen: Color(0xFFFBFCFE),
    track: Color(0xFFCBD6E6),
    off: Color(0xFFBECADD),
    icon: Color(0xFF76839A),
    primary: Color(0xFF2F4E7A),
    onPrimary: Color(0xFFFBFCFE),
    title: Color(0xFF232B3A),
    body: Color(0xFF232B3A),
    muted: Color(0xFF5A6579),
    disabled: Color(0xFFB3BED0),
    destructive: Color(0xFF9C4A3A),
    toast: Color(0xFF232B3A),
    onToast: Color(0xFFFBFCFE),
    hero: Color(0xFF2F4E7A),
    onHero: Color(0xFFFBFCFE),
    onHeroMuted: Color(0xFFCFDCEF),
    heroTrack: Color(0xFF58749D),
    heroButton: Color(0xFFFBFCFE),
    onHeroButton: Color(0xFF2F4E7A),
  );

  /// Soft black with pale blue.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF11141A),
    card: Color(0xFF1B1F27),
    tint: Color(0xFF272E3A),
    selected: Color(0xFF262D39),
    tonal: Color(0xFF252B36),
    chosen: Color(0xFF3D485A),
    track: Color(0xFF364050),
    off: Color(0xFF465164),
    icon: Color(0xFF8590A3),
    primary: Color(0xFFA9C3E8),
    onPrimary: Color(0xFF1A2433),
    title: Color(0xFFDADFE8),
    body: Color(0xFFDADFE8),
    muted: Color(0xFF99A3B4),
    disabled: Color(0xFF4B566A),
    destructive: Color(0xFFE2A08F),
    toast: Color(0xFFDADFE8),
    onToast: Color(0xFF1B1F27),
    hero: Color(0xFF23344F),
    onHero: Color(0xFFE6ECF5),
    onHeroMuted: Color(0xFFAEBED6),
    heroTrack: Color(0xFF43597C),
    heroButton: Color(0xFFA9C3E8),
    onHeroButton: Color(0xFF1A2433),
  );

  /// Warm paper with the same blue.
  static const sepia = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFEFE8D9),
    card: Color(0xFFFAF6EC),
    tint: Color(0xFFEDE4D2),
    selected: Color(0xFFF2EBDC),
    tonal: Color(0xFFE5DBC6),
    chosen: Color(0xFFFAF6EC),
    track: Color(0xFFD6C9B0),
    off: Color(0xFFCABC9F),
    icon: Color(0xFF857963),
    primary: Color(0xFF2F4E7A),
    onPrimary: Color(0xFFFBFCFE),
    title: Color(0xFF352E22),
    body: Color(0xFF352E22),
    muted: Color(0xFF6A5E4A),
    disabled: Color(0xFFBFB196),
    destructive: Color(0xFF9C4A3A),
    toast: Color(0xFF352E22),
    onToast: Color(0xFFFAF6EC),
    hero: Color(0xFF2F4E7A),
    onHero: Color(0xFFFBF7EE),
    onHeroMuted: Color(0xFFD8DFEA),
    heroTrack: Color(0xFF58749D),
    heroButton: Color(0xFFFAF6EC),
    onHeroButton: Color(0xFF2F4E7A),
  );

  /// Around a cover that lies on a card: a white one does not melt into it.
  BoxShadow get coverLine => BoxShadow(color: track, spreadRadius: 1);

  /// Under a kitab that is lifted to be put elsewhere: only what is in the hand has a shadow, and a small menu.
  List<BoxShadow> get liftShadow => [
    BoxShadow(
      color: brightness == Brightness.dark ? const Color(0x99000000) : const Color(0x3D141E30),
      blurRadius: 36,
      offset: const Offset(0, 16),
    ),
  ];

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) => t < 0.5 || other == null ? this : other;
}
