/// Strips raw `MEDIA:\S+` lines from Hermes HUD text.
String stripHermesMediaLines(String text) {
  final kept = <String>[];
  var sawMedia = false;
  for (final line in text.split('\n')) {
    if (RegExp(r'MEDIA:\S+').hasMatch(line.trim())) {
      sawMedia = true;
      continue;
    }
    kept.add(line);
  }
  final stripped = kept.join('\n').trim();
  if (stripped.isEmpty && sawMedia) {
    return '[media]';
  }
  return stripped.isEmpty ? text.trim() : stripped;
}
