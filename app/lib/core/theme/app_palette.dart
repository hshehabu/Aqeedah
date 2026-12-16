import 'package:flutter/material.dart';

/// Colour tokens: the structure of the Dusty Green design system (Riyad, Tafaseer) in ink
/// blue, so this app is recognised at a glance. Light, dark and sepia variants.
///
/// Widgets read these through `AppPalette.of(context)` when the Material
/// [ColorScheme] has no matching role (borders, the soft control surface, the page
/// behind the kitab scans).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.canvas,
    required this.controlSurface,
    required this.secondaryNeutral,
    required this.border,
    required this.secondaryBorder,
    required this.primary,
    required this.primaryDark,
    required this.onPrimary,
    required this.title,
    required this.body,
    required this.muted,
    required this.destructive,
    required this.kitabDesk,
    required this.toast,
    required this.onToast,
  });

  final Brightness brightness;

  /// Screens, sheets and dialogs.
  final Color canvas;

  /// Inactive pills, banners, inputs, the player panel.
  final Color controlSurface;

  /// Active pill fill, number tiles, completed badges.
  final Color secondaryNeutral;

  /// 1px borders on cards, pills and dividers.
  final Color border;
  final Color secondaryBorder;
  final Color primary;
  final Color primaryDark;
  final Color onPrimary;

  /// Titles and app bar text.
  final Color title;

  /// Reading text.
  final Color body;

  /// Subtitles, badges, hints.
  final Color muted;
  final Color destructive;

  /// Behind the scanned kitab pages (the scans themselves stay black on white).
  final Color kitabDesk;
  final Color toast;
  final Color onToast;

  static const radius = 10.0;
  static const sheetRadius = 14.0;

  static AppPalette of(BuildContext context) => Theme.of(context).extension<AppPalette>()!;

  static const light = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFFFFFFF),
    controlSurface: Color(0xFFF4F6FA),
    secondaryNeutral: Color(0xFFE6EBF3),
    border: Color(0xFFD6DDE8),
    secondaryBorder: Color(0xFFBFCADB),
    primary: Color(0xFF2F4E78),
    primaryDark: Color(0xFF1F3657),
    onPrimary: Color(0xFFFFFFFF),
    title: Color(0xFF1A2333),
    body: Color(0xFF273142),
    muted: Color(0xFF5A6780),
    destructive: Color(0xFFB85D43),
    kitabDesk: Color(0xFFE6EBF3),
    toast: Color(0xFF1A2333),
    onToast: Color(0xFFFFFFFF),
  );

  /// Night blue canvas with pale blue text and borders.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    canvas: Color(0xFF10141B),
    controlSurface: Color(0xFF19202A),
    secondaryNeutral: Color(0xFF232D3B),
    border: Color(0xFF2C3848),
    secondaryBorder: Color(0xFF3A4960),
    primary: Color(0xFF9CB9DE),
    primaryDark: Color(0xFFBBD0EC),
    onPrimary: Color(0xFF0F1B2B),
    title: Color(0xFFE9EEF5),
    body: Color(0xFFD4DCE7),
    muted: Color(0xFF93A1B5),
    destructive: Color(0xFFE0896F),
    kitabDesk: Color(0xFF0A0D12),
    toast: Color(0xFFE9EEF5),
    onToast: Color(0xFF10141B),
  );

  /// Warm paper with the same blue accents.
  static const sepia = AppPalette(
    brightness: Brightness.light,
    canvas: Color(0xFFF7F1E3),
    controlSurface: Color(0xFFF0E8D5),
    secondaryNeutral: Color(0xFFE7DDC5),
    border: Color(0xFFDCCFB1),
    secondaryBorder: Color(0xFFCDBD99),
    primary: Color(0xFF2F4E78),
    primaryDark: Color(0xFF1F3657),
    onPrimary: Color(0xFFFFFFFF),
    title: Color(0xFF2B2416),
    body: Color(0xFF3A3020),
    muted: Color(0xFF6D604B),
    destructive: Color(0xFFB85D43),
    kitabDesk: Color(0xFFE7DDC5),
    toast: Color(0xFF2B2416),
    onToast: Color(0xFFF7F1E3),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) => t < 0.5 || other == null ? this : other;
}
