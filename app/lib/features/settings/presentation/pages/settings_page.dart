import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fading_top.dart';
import '../../../../core/widgets/icon_row.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/sheet_title.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/data/storage_places.dart';
import '../../../downloads/presentation/downloads_providers.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../reminder/presentation/widgets/reminder_sheet.dart';
import '../../domain/entities/app_settings.dart';
import '../settings_providers.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// Six rows on three cards: a name, and at the end what it is set to. Whatever
/// needs choosing opens in a sheet, so the page itself stays short. Who made the app stands at the foot.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));

  static const _languageNames = {'am': 'አማርኛ', 'ar': 'العربية', 'en': 'English'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    ref.watch(downloadsProvider); // refresh the storage figure when downloads change
    final bytes = ref.read(downloadsProvider.notifier).totalBytes;
    final reminders = settings.reminders;
    final edge = pageEdge(context, maxWidth: listWidth);

    return Scaffold(
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            PageHeader(maxWidth: listWidth, title: Text(t.settings)),
            Expanded(
              child: FadingTop(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(edge, 4, edge, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          spacing: 16,
                          children: [
                            SoftCard(
                              child: Column(
                                children: [
                                  IconRow(
                                    icon: AppIcons.stairs,
                                    title: t.stepByStep,
                                    subtitle: t.stepByStepHelp,
                                    onTap: () => ctrl.setStepByStep(!settings.stepByStep),
                                    trailing: Switch(value: settings.stepByStep, onChanged: ctrl.setStepByStep),
                                  ),
                                  IconRow(
                                    icon: AppIcons.bell,
                                    title: t.dailyReminder,
                                    // One: when it comes. More: how many; the sheet has them all.
                                    subtitle: reminders.length == 1
                                        ? reminderWhen(context, reminders.values.single)
                                        : null,
                                    trailing: _Value(reminders.length > 1 ? '${reminders.length}' : ''),
                                    onTap: () => showAppSheet<void>(context, const _RemindersSheet(), side: 20),
                                  ),
                                  IconRow(
                                    icon: AppIcons.bulb,
                                    title: t.keepAwake,
                                    subtitle: t.keepAwakeHelp,
                                    onTap: () => ctrl.setKeepAwake(!settings.keepAwake),
                                    trailing: Switch(value: settings.keepAwake, onChanged: ctrl.setKeepAwake),
                                  ),
                                ],
                              ),
                            ),
                            SoftCard(
                              child: Column(
                                children: [
                                  IconRow(icon: AppIcons.sun, title: t.appearance),
                                  _Themes(selected: settings.theme, onPick: ctrl.setTheme),
                                ],
                              ),
                            ),
                            SoftCard(
                              child: Column(
                                children: [
                                  IconRow(
                                    icon: AppIcons.globe,
                                    title: t.language,
                                    trailing: _Value(
                                      _languageNames[Localizations.localeOf(context).languageCode] ?? '',
                                    ),
                                    onTap: () => showAppSheet<void>(context, const _LanguageSheet(), side: 20),
                                  ),
                                  IconRow(
                                    icon: AppIcons.download,
                                    title: t.downloads,
                                    trailing: _Value(t.megabytes(bytes == 0 ? '0' : formatMegabytes(bytes))),
                                    onTap: () => showAppSheet<void>(context, const _DownloadsSheet(), side: 20),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // At the foot of the page, or after the cards when they fill it.
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(alignment: Alignment.bottomCenter, child: _MadeBy()),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MadeBy extends StatelessWidget {
  const _MadeBy();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final small = TextStyle(fontSize: 14, height: 21 / 14, color: p.muted);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 28, 20, 20 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(AppLocalizations.of(context).madeBy, style: small),
          Text(
            AppInfo.maker,
            style: TextStyle(fontSize: 16, height: 26 / 16, fontWeight: FontWeight.w600, color: p.title),
          ),
          Text(AppInfo.version, style: small),
        ],
      ),
    );
  }
}

/// What a row is set to, and that a tap opens it.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (text.isNotEmpty) Text(text, style: TextStyle(fontSize: 15, color: p.muted)),
        Icon(AppIcons.forward, size: 18, color: p.icon),
      ],
    );
  }
}

/// Every kitab with its bell, so all the times are seen in one place. A tap sets one.
class _RemindersSheet extends ConsumerWidget {
  const _RemindersSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AppPalette.of(context);
    final reminders = ref.watch(settingsProvider.select((s) => s.reminders));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(AppLocalizations.of(context).dailyReminder),
        for (final kitab in [...?ref.watch(shelfProvider).value?.map((b) => b.kitab)])
          InkWell(
            onTap: () => showReminderSheet(context, kitab),
            borderRadius: BorderRadius.circular(AppPalette.rowRadius),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KitabName(kitab, size: 16, height: 26, bold: false, maxLines: 1),
                          if (reminders[kitab.number] case final reminder?)
                            Text(reminderWhen(context, reminder), style: TextStyle(fontSize: 14, color: p.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ReminderIcon(on: reminders.containsKey(kitab.number)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LanguageSheet extends ConsumerWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final selected = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(t.language),
        for (final code in AppSettings.supportedLanguages)
          _Option(
            label: SettingsPage._languageNames[code]!,
            selected: selected == code,
            onTap: () {
              ref.read(settingsProvider.notifier).setLanguage(code);
              Navigator.pop(context);
            },
          ),
      ],
    );
  }
}

/// Where the lessons are kept, as the file manager shows it, and a choice when the phone
/// has a memory card.
class _DownloadsSheet extends ConsumerWidget {
  const _DownloadsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final places = ref.watch(storagePlacesProvider).value ?? const <StoragePlace>[];
    final choice = ref.watch(storageChoiceProvider);
    final at = places.where((s) => s.path == choice).firstOrNull ?? places.firstOrNull;
    String free(StoragePlace s) => t.freeSpace((s.freeBytes / (1 << 30)).toStringAsFixed(1));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(t.downloads),
        if (places.length > 1) ...[
          for (final place in places)
            _Option(
              icon: place.isCard ? Icons.sd_card_outlined : Icons.smartphone_rounded,
              label: place.isCard ? t.memoryCard : t.phoneStorage,
              detail: free(place),
              selected: place == at,
              onTap: () => ref.read(storageChoiceProvider.notifier).choose(place),
            ),
          const SizedBox(height: 10),
        ],
        if (at != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.canvas, borderRadius: BorderRadius.circular(AppPalette.rowRadius)),
            child: Row(
              children: [
                Icon(Icons.folder_outlined, size: 22, color: p.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ContentConfig.folder, style: TextStyle(fontSize: 15, color: p.title)),
                      const SizedBox(height: 2),
                      // A path reads from left to right in every language.
                      Text(
                        at.path.substring(at.path.indexOf('Android/').clamp(0, at.path.length)).replaceAll('/', ' › '),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 14, color: p.muted, height: 1.4),
                      ),
                    ],
                  ),
                ),
                if (places.length == 1) ...[
                  const SizedBox(width: 8),
                  Text(free(at), style: TextStyle(fontSize: 14, color: p.muted)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.selected, required this.onTap, this.icon, this.detail});

  final String label;
  final String? detail;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppPalette.rowRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: p.muted), const SizedBox(width: 12)],
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 15, color: selected ? p.primary : p.title)),
              ),
              if (detail != null) Text(detail!, style: TextStyle(fontSize: 14, color: p.muted)),
              SizedBox(width: 34, child: selected ? Icon(AppIcons.check, size: 20, color: p.primary) : null),
            ],
          ),
        ),
      ),
    );
  }
}

/// The themes in their own colours, with their names; "auto" is half light, half dark.
class _Themes extends StatelessWidget {
  const _Themes({required this.selected, required this.onPick});

  final ThemePreference selected;
  final ValueChanged<ThemePreference> onPick;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final white = AppPalette.light.card, black = AppPalette.dark.card;
    // A little stronger than the cream of the cards, or it would look white among the others.
    const cream = Color(0xFFF0E5CD);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
      child: Row(
        spacing: 8,
        children: [
          for (final (theme, name, left, right) in [
            (ThemePreference.system, t.themeSystem, white, black),
            (ThemePreference.light, t.themeLight, white, white),
            (ThemePreference.sepia, t.themeSepia, cream, cream),
            (ThemePreference.dark, t.themeDark, black, black),
          ])
            Expanded(
              child: Semantics(
                button: true,
                selected: theme == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(theme),
                  child: Column(
                    children: [
                      Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: theme == selected ? p.primary : p.track,
                            width: theme == selected ? 2.5 : 1,
                          ),
                          gradient: LinearGradient(colors: [left, left, right, right], stops: const [0, .5, .5, 1]),
                        ),
                        child: theme == selected
                            ? Icon(
                                AppIcons.check,
                                size: 22,
                                color: left == right && left != black
                                    ? AppPalette.light.primary
                                    : AppPalette.dark.primary,
                              )
                            : null,
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: theme == selected ? FontWeight.w600 : FontWeight.w400,
                            color: theme == selected ? p.title : p.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
