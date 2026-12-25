const List<String> _sharpNotes = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
];

const Map<String, int> _noteIndex = {
  'C': 0, 'C#': 1, 'Db': 1,
  'D': 2, 'D#': 3, 'Eb': 3,
  'E': 4,
  'F': 5, 'F#': 6, 'Gb': 6,
  'G': 7, 'G#': 8, 'Ab': 8,
  'A': 9, 'A#': 10, 'Bb': 10,
  'B': 11,
};

final RegExp _chordPattern = RegExp(
  r'^([A-G])(#|b)?((?:maj|min|m|sus|add|dim|aug)?[0-9]{0,2}(?:[#b][0-9]{0,2})?)?(\/([A-G])(#|b)?)?$',
);

String? _transposeChordToken(String token, int semitones) {
  final match = _chordPattern.firstMatch(token);
  if (match == null) return null; // chord ekak nemei, ehemama athera

  String shiftNote(String root, String? accidental) {
    final key = root + (accidental ?? '');
    final idx = _noteIndex[key];
    if (idx == null) return root;
    int newIdx = (idx + semitones) % 12;
    if (newIdx < 0) newIdx += 12;
    return _sharpNotes[newIdx];
  }

  final rootNote = shiftNote(match.group(1)!, match.group(2));
  final suffix = match.group(3) ?? '';
  var result = rootNote + suffix;

  if (match.group(5) != null) {
    final bassNote = shiftNote(match.group(5)!, match.group(6));
    result += '/$bassNote';
  }

  return result;
}

String _transposeLine(String line, int semitones) {
  final wordPattern = RegExp(r'\S+');
  final words = wordPattern.allMatches(line).map((m) => m.group(0)!).toList();
  if (words.isEmpty) return line;

  // Line eke words walin keeyak chord widihata match wenawada balala,
  // half ekakata wadi nam meka "chord line" ekak widihata handle karanawa.
  final chordCount = words.where((w) => _chordPattern.hasMatch(w)).length;
  if (chordCount / words.length < 0.5) return line; // lyrics line, wenas karanne na

  return line.replaceAllMapped(wordPattern, (match) {
    final word = match.group(0)!;
    return _transposeChordToken(word, semitones) ?? word;
  });
}

/// Full lyrics+chords text eka semitones ganana anuwa transpose karanawa.
/// Positive semitones = key wadi karanawa, negative = adu karanawa.
String transposeText(String text, int semitones) {
  if (semitones == 0) return text;
  return text.split('\n').map((line) => _transposeLine(line, semitones)).join('\n');
}