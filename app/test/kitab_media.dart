import 'package:aqeedah/features/player/data/kitab_files.dart';

/// The kitabs do not come inside the app: the tests read them where they were measured, on this computer.
const kitabMedia = 'C:/Users/Admin/Music/Aqeedah/kitab';

/// As on a phone that has downloaded them all.
void useKitabs() => KitabFiles.folder = kitabMedia;
