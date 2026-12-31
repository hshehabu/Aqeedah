import 'package:flutter/widgets.dart';

/// The app's own icons, 24 x 24 with rounded lines, drawn by ../tools/make-icons.py.
abstract final class AppIcons {
  static const _family = 'AppIcons';

  /// Points to the other side in Arabic.
  static const back = IconData(0xe000, fontFamily: _family, matchTextDirection: true);
  static const forward = IconData(0xe001, fontFamily: _family, matchTextDirection: true);
  static const down = IconData(0xe002, fontFamily: _family);
  static const check = IconData(0xe003, fontFamily: _family);
  static const close = IconData(0xe004, fontFamily: _family);
  static const settings = IconData(0xe005, fontFamily: _family);
  static const bell = IconData(0xe006, fontFamily: _family);
  static const bellOn = IconData(0xe007, fontFamily: _family);
  static const book = IconData(0xe008, fontFamily: _family);
  static const headphones = IconData(0xe009, fontFamily: _family);
  static const download = IconData(0xe00a, fontFamily: _family);
  static const play = IconData(0xe00b, fontFamily: _family);
  static const pause = IconData(0xe00c, fontFamily: _family);
  static const previous = IconData(0xe00d, fontFamily: _family);
  static const next = IconData(0xe00e, fontFamily: _family);
  static const back10 = IconData(0xe00f, fontFamily: _family);
  static const forward10 = IconData(0xe010, fontFamily: _family);
  static const repeat = IconData(0xe011, fontFamily: _family);
  static const repeatOne = IconData(0xe012, fontFamily: _family);
  static const bookmark = IconData(0xe013, fontFamily: _family);
  static const bookmarks = IconData(0xe014, fontFamily: _family);
  static const lock = IconData(0xe015, fontFamily: _family);
  static const stairs = IconData(0xe016, fontFamily: _family);
  static const sun = IconData(0xe017, fontFamily: _family);
  static const globe = IconData(0xe018, fontFamily: _family);
  static const bulb = IconData(0xe019, fontFamily: _family);
  static const list = IconData(0xe01a, fontFamily: _family, matchTextDirection: true);
  static const covers = IconData(0xe01b, fontFamily: _family);
  static const undo = IconData(0xe01c, fontFamily: _family, matchTextDirection: true);
  static const pen = IconData(0xe01d, fontFamily: _family);
  static const search = IconData(0xe01e, fontFamily: _family);
  static const timer = IconData(0xe01f, fontFamily: _family);
  static const sort = IconData(0xe020, fontFamily: _family);
}
