/// Application-level element clipboard (works reliably even on plain LAN HTTP).
library;

import 'package:mta_label_domain/mta_label_domain.dart';

/// Stores copied [LabelElement]s in memory without requiring browser HTTPS
/// `navigator.clipboard` permissions.
class InternalElementClipboard {
  LabelElement? _copied;

  bool get hasData => _copied != null;

  void copy(LabelElement element) {
    _copied = element;
  }

  LabelElement? cloneWithNewId(String newId, {int offsetUm = 3000}) {
    final src = _copied;
    if (src == null) return null;
    final map = src.toJson();
    map['id'] = newId;
    map['xUm'] = src.xUm + offsetUm;
    map['yUm'] = src.yUm + offsetUm;
    map['name'] = '${src.name} (Kopya)';
    return LabelElement.fromJson(map);
  }
}
