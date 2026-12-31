import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/page_slide.dart';
import '../../features/settings/domain/entities/app_settings.dart';

/// Light, dark and sepia themes in ink blue: calm cards without shadows, round corners, pill buttons.
/// Arabic in Almarai, Latin letters and digits in the phone's own font, Amharic in Noto Sans Ethiopic.
abstract final class AppTheme {
  /// [arabic]: the interface is in Arabic.
  static ThemeData light({bool arabic = false}) => build(AppPalette.light, arabic: arabic);

  static ThemeData dark({bool arabic = false}) => build(AppPalette.dark, arabic: arabic);

  static ThemeData sepia({bool arabic = false}) => build(AppPalette.sepia, arabic: arabic);

  static ThemeData build(AppPalette p, {bool arabic = false}) {
    final family = arabic ? UiFonts.arabic : UiFonts.latin;
    final fallback = arabic ? UiFonts.fallback : UiFonts.latinFallback;
    TextStyle ui({double? size, FontWeight? weight, Color? color}) =>
        TextStyle(fontFamily: family, fontFamilyFallback: fallback, fontSize: size, fontWeight: weight, color: color);
    final colors = ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.tint,
      onPrimaryContainer: p.primary,
      secondary: p.primary,
      onSecondary: p.onPrimary,
      secondaryContainer: p.tint,
      onSecondaryContainer: p.primary,
      tertiary: p.primary,
      onTertiary: p.onPrimary,
      error: p.destructive,
      onError: p.onPrimary,
      surface: p.card,
      onSurface: p.body,
      onSurfaceVariant: p.muted,
      surfaceContainerLowest: p.card,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.card,
      surfaceContainerHighest: p.tint,
      outline: p.off,
      outlineVariant: p.track,
      inverseSurface: p.toast,
      onInverseSurface: p.onToast,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: colors, fontFamily: family, fontFamilyFallback: fallback);
    final text = base.textTheme.apply(
      bodyColor: p.body,
      displayColor: p.title,
      fontFamily: family,
      fontFamilyFallback: fallback,
    );
    const pill = StadiumBorder();

    return base.copyWith(
      extensions: [p],
      scaffoldBackgroundColor: p.canvas,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: PageSlide()}),
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: p.title),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: p.title),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: p.muted),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      dividerTheme: DividerThemeData(color: p.tint, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          textStyle: ui(size: 16, weight: FontWeight.w600),
          shape: pill,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: ui(size: 14, weight: FontWeight.w600),
          shape: pill,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(shape: const CircleBorder())),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(p.card),
        thumbIcon: const WidgetStatePropertyAll(Icon(null)), // as large when it is off
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.primary : p.icon,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 5,
        activeTrackColor: p.primary,
        inactiveTrackColor: p.track,
        thumbColor: p.primary,
        thumbShape: RingThumb(p.card),
        trackShape: const EvenTrack(),
        overlayColor: p.primary.withValues(alpha: 0.12),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.card,
        // A small menu lies over what it belongs to: beside a lifted kitab the only shadow there is.
        elevation: 6,
        shadowColor: const Color(0x4D141E30),
        // The thin edge is for the dark pages, where no shadow is seen.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.track),
        ),
        textStyle: ui(size: 15, color: p.title),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppPalette.cardRadius)),
        titleTextStyle: ui(size: 18, weight: FontWeight.w600, color: p.title),
        contentTextStyle: ui(size: 15, color: p.body).copyWith(height: 1.5),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        modalBackgroundColor: p.card,
        modalBarrierColor: const Color(0x70141E32),
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: p.off,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppPalette.sheetRadius)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.toast,
        contentTextStyle: ui(size: 14, color: p.onToast),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary, linearTrackColor: p.track),
      iconTheme: IconThemeData(color: p.title),
    );
  }

  /// (light theme, dark theme, mode) for MaterialApp.
  static (ThemeData, ThemeData, ThemeMode) forPreference(ThemePreference preference, {bool arabic = false}) =>
      switch (preference) {
        ThemePreference.system => (light(arabic: arabic), dark(arabic: arabic), ThemeMode.system),
        ThemePreference.light => (light(arabic: arabic), dark(arabic: arabic), ThemeMode.light),
        ThemePreference.dark => (light(arabic: arabic), dark(arabic: arabic), ThemeMode.dark),
        ThemePreference.sepia => (sepia(arabic: arabic), dark(arabic: arabic), ThemeMode.light),
      };
}

/// The part already heard is as thin as the rest of the line.
class EvenTrack extends RoundedRectSliderTrackShape {
  const EvenTrack();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) => super.paint(
    context,
    offset,
    parentBox: parentBox,
    sliderTheme: sliderTheme,
    enableAnimation: enableAnimation,
    textDirection: textDirection,
    thumbCenter: thumbCenter,
    secondaryOffset: secondaryOffset,
    isDiscrete: isDiscrete,
    isEnabled: isEnabled,
    additionalActiveTrackHeight: 0,
  );
}

/// A dot in the app's colour with a ring of the card around it, which lifts it off the line.
class RingThumb extends SliderComponentShape {
  const RingThumb(this.ring);

  final Color ring;

  static const _radius = 13.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.fromRadius(_radius - 3);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(center, _radius, Paint()..color = ring);
    canvas.drawCircle(center, _radius - 3, Paint()..color = sliderTheme.thumbColor!);
  }
}
