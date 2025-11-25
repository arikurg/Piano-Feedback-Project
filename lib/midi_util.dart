class MidiUtil {
  static final List<String> _noteNames = [
    "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"
  ];

  /// Converts a MIDI number (e.g., 60) to a Note Name (e.g., "C4")
  static String getName(int midiCode) {
    // 0 usually represents a Rest or Silence in our logic
    if (midiCode <= 0) return "--"; 
    
    // Safety check for noise or invalid data
    if (midiCode > 127) return "?"; 

    // MIDI math: 
    // Octave is (Note / 12) - 1
    // Note Index is Note % 12
    int octave = (midiCode ~/ 12) - 1;
    int noteIndex = midiCode % 12;
    
    return "${_noteNames[noteIndex]}$octave";
  }
}

class PracticeRecord {
  final String songTitle;
  final double score;
  final DateTime date;

  PracticeRecord({
    required this.songTitle, 
    required this.score, 
    required this.date
  });
}

class HistoryService {
  // A static list to hold data while the app runs
  static final List<PracticeRecord> _history = [];

  static void addResult(String songTitle, double score) {
    _history.add(PracticeRecord(
      songTitle: songTitle, 
      score: score, 
      date: DateTime.now()
    ));
    // Sort so newest is always first
    _history.sort((a, b) => b.date.compareTo(a.date));
  }

  static List<PracticeRecord> getHistory() {
    return _history;
  }
}