import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/undo_message.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../../domain/entities/kitab.dart';
import '../providers/lessons_providers.dart';
import 'kitab_shelf.dart';
import 'order_sheet.dart';
import 'view_switch.dart';

/// All the kitabs under their title, as covers or as a list, in an order the student can arrange ([KitabShelf]).
class ShelfSection extends ConsumerStatefulWidget {
  const ShelfSection({super.key, required this.books});

  /// In the order of the student.
  final List<KitabLessons> books;

  @override
  ConsumerState<ShelfSection> createState() => _ShelfSectionState();
}

class _ShelfSectionState extends ConsumerState<ShelfSection> {
  static const _gap = 10.0;

  void _arrange(List<int> order) {
    final study = [...?ref.read(kitabLessonsProvider).value?.map((b) => b.kitab.number)];
    final settings = ref.read(settingsProvider.notifier), before = ref.read(settingsProvider).kitabOrder;
    // Put back by hand: nothing to remember, and a kitab that comes later finds its place.
    settings.setKitabOrder(listEquals(order, study) ? const [] : order);
    showUndo(context, AppLocalizations.of(context).orderChanged, () => settings.setKitabOrder(before));
  }

  Future<void> _chooseOrder() async {
    final order = await showAppSheet<List<int>>(context, const OrderSheet(), side: 12);
    if (order != null && mounted) _arrange(order);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final list = ref.watch(settingsProvider.select((s) => s.kitabList));
    final low = isLow(context), side = pageEdge(context);
    final width = MediaQuery.sizeOf(context).width - 2 * side;
    int fitting(double each) => ((width + _gap) / (each + _gap)).round();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: SectionTitle(t.allKutub)),
              Tooltip(
                message: t.order,
                child: InkResponse(
                  radius: 24,
                  onTap: _chooseOrder,
                  child: SizedBox.square(dimension: 44, child: Icon(AppIcons.sort, size: 22, color: p.primary)),
                ),
              ),
              const SizedBox(width: 6),
              ViewSwitch(list: list, onChanged: ref.read(settingsProvider.notifier).setKitabList),
            ],
          ),
          SizedBox(height: low ? 8 : 12),
          KitabShelf(
            books: widget.books,
            list: list,
            columns: list ? (width / 340).floor().clamp(1, 3) : fitting(low ? 132 : 184).clamp(2, 7),
            gap: _gap,
            onArranged: _arrange,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 0),
            child: Text(
              t.moveHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: p.muted),
            ),
          ),
        ],
      ),
    );
  }
}
