/// Application-level element clipboard & clean sequential duplicate naming.
library;

import 'package:mta_label_domain/mta_label_domain.dart';

final RegExp _kopyaSuffixRegex = RegExp(
  r'(?:\s*\(Kopya(?:\s+\d+)?\))+$',
  caseSensitive: false,
);
final RegExp _trailingNumRegex = RegExp(r'\s+(\d+)$');

/// Produces a clean sequential copy name (`Metin` -> `Metin 2` -> `Metin 3`)
/// instead of stacking `(Kopya) (Kopya) (Kopya)`.
String nextCopyLayerName(String originalName, Iterable<String> existingNames) {
  var base = originalName.trim().replaceAll(_kopyaSuffixRegex, '').trim();
  base = base.replaceAll(_trailingNumRegex, '').trim();
  if (base.isEmpty) base = 'Öge';

  final used = existingNames.map((n) => n.trim().toLowerCase()).toSet();
  var n = 2;
  while (used.contains('$base $n'.toLowerCase())) {
    n++;
  }
  return '$base $n';
}

/// Stores copied [LabelElement]s in memory without requiring browser HTTPS
/// `navigator.clipboard` permissions.
class InternalElementClipboard {
  LabelElement? _copied;

  bool get hasData => _copied != null;

  void copy(LabelElement element) {
    _copied = element;
  }

  LabelElement? cloneWithNewId(
    String newId, {
    int offsetUm = 3000,
    Iterable<String> existingNames = const [],
  }) {
    final src = _copied;
    if (src == null) return null;
    final map = src.toJson();
    map['id'] = newId;
    map['xUm'] = src.xUm + offsetUm;
    map['yUm'] = src.yUm + offsetUm;
    map['name'] = nextCopyLayerName(src.name, existingNames);
    return LabelElement.fromJson(map);
  }
}
