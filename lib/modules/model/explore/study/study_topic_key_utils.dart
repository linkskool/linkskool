import 'dart:convert';

String buildStudyStableKey(String prefix, Object? value) {
  final hash = _fnv1a32(jsonEncode(value));
  return '${prefix}_${hash.toRadixString(16)}';
}

int stableStudySeed(Object? value) {
  final hash = _fnv1a32(jsonEncode(value));
  return hash == 0 ? 1 : hash;
}

int _fnv1a32(String input) {
  var hash = 0x811C9DC5;
  for (final codeUnit in input.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}
