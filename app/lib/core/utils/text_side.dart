import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// The side a student's own words begin on: Arabic from the right, whatever the language of the app.
TextDirection sideOf(String text) => Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;
