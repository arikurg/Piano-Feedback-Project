import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pitch_detection/flutter_pitch_detection.dart';
import 'midi_util.dart'; // Ensure this matches your file name

// ---------------------------------------------------------------------------
// 1. DATA MODELS
// ---------------------------------------------------------------------------

class Song {
  final String title;
  final int bpm;
  final List<int> midiNotes; 

  Song({required this.title, required this.bpm, required this.midiNotes});
}

class SongDatabase {
  static List<Song> getSongs() {
    return [
      Song(
        title: "Twinkle Twinkle Little Star",
        bpm: 80,
        midiNotes: [60, 60, 67, 67, 69, 69, 67, 67, 65, 65, 64, 64, 62, 62, 60, 60],
      ),
      Song(
        title: "Mary Had a Little Lamb",
        bpm: 100,
        midiNotes: [64, 62, 60, 62, 64, 64, 64, 64, 62, 62, 62, 62, 64, 67, 67, 67],
      ),
      Song(
        title: "C Major Scale",
        bpm: 60,
        midiNotes: [60, 62, 64, 65, 67, 69, 71, 72],
      )
    ];
  }
}

class ScoreCalculator {
  static double calculateScore(List<int> reference, List<int> recorded) {
    if (reference.isEmpty) return 0.0;
    int correctHits = 0;
    for (int i = 0; i < reference.length; i++) {
      if (i >= recorded.length) break;
      if (reference[i] == recorded[i]) correctHits++;
      else if (reference[i] == 0 && recorded[i] == 0) correctHits++;
    }
    return (correctHits / reference.length) * 100;
  }
}

// ---------------------------------------------------------------------------
// 2. MAIN APP & NAVIGATION
// ---------------------------------------------------------------------------

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MusicApp());
}

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Piano Trainer',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const MainScreen(), // We now point to a MainScreen with Tabs
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // The two main pages of our app
  final List<Widget> _pages = [
    const SongSelectionPage(),
    const HistoryPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.music_note), label: 'Songs'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue,
        onTap: _onItemTapped,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. SCREENS
// ---------------------------------------------------------------------------

// --- Tab 1: Song List ---
class SongSelectionPage extends StatelessWidget {
  const SongSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final songs = SongDatabase.getSongs();
    return Scaffold(
      appBar: AppBar(title: const Text("Select a Song")),
      body: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              leading: CircleAvatar(child: Text("${index + 1}")),
              title: Text(song.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text("BPM: ${song.bpm}"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PitchDetectionPage(selectedSong: song)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// --- Tab 2: History Page ---
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Get data from our service
    final history = HistoryService.getHistory();

    return Scaffold(
      appBar: AppBar(title: const Text("Practice History")),
      body: history.isEmpty
          ? const Center(child: Text("No attempts yet. Go play a song!", style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              itemCount: history.length,
              itemBuilder: (context, index) {
                final record = history[index];
                
                // Color code the score
                Color scoreColor = Colors.red;
                if (record.score > 80) scoreColor = Colors.green;
                else if (record.score > 50) scoreColor = Colors.orange;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: Icon(Icons.grade, color: scoreColor),
                    title: Text(record.songTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      "${record.date.month}/${record.date.day} at ${record.date.hour}:${record.date.minute.toString().padLeft(2, '0')}",
                    ),
                    trailing: Text(
                      "${record.score.toStringAsFixed(1)}%",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: scoreColor),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// --- The Game/Recorder Screen ---
class PitchDetectionPage extends StatefulWidget {
  final Song selectedSong;
  const PitchDetectionPage({super.key, required this.selectedSong});

  @override
  State<PitchDetectionPage> createState() => PitchDetectionState();
}

class PitchDetectionState extends State<PitchDetectionPage> {
  final pitchDetector = FlutterPitchDetection();
  Timer? _recordingTimer;
  List<int> recordedFrequencies = [];
  int currentMidiNote = 0;
  bool isRecording = false;
  int currentIndex = 0;
  String statusMessage = "Ready";
  bool startOfRecording = true;

  @override
  void initState() {
    super.initState();
    recordedFrequencies = List.filled(widget.selectedSong.midiNotes.length, 0);
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    pitchDetector.stopDetection();
    super.dispose();
  }

  Future<void> startRecording() async {
    setState(() {
      isRecording = true;
      currentIndex = 0;
      statusMessage = "Get Ready...";
      recordedFrequencies = List.filled(widget.selectedSong.midiNotes.length, 0);
      startOfRecording = true;
    });

    try { await pitchDetector.startDetection(); } catch (e) { debugPrint("$e"); }

    double eightNoteDurationMs = (60000 / widget.selectedSong.bpm);
    int ticks = 0;
    int preRollBeats = 8; 

    _recordingTimer = Timer.periodic(Duration(milliseconds: eightNoteDurationMs.round()), (timer) async {
      if (!mounted) return;

      if (ticks < preRollBeats) {
        setState(() => statusMessage = "Starts in: ${preRollBeats - ticks}");
        ticks++;
        return;
      } else if (currentIndex < widget.selectedSong.midiNotes.length) {
        int detectedNote = 0;
        try { detectedNote = await pitchDetector.getMidiNote() + 12; } catch (e) {}
        if (detectedNote > 108) detectedNote = 0;

        setState(() {
          statusMessage = "Recording...";
          currentMidiNote = detectedNote > 0 ? detectedNote : 0;
          recordedFrequencies[currentIndex] = currentMidiNote;
          if (startOfRecording) {
            startOfRecording = false;
          }
          else {
            currentIndex++;
          }
        });
      } else {
        finishRecording();
      }
    });
  }

  void finishRecording() async {
    _recordingTimer?.cancel();
    await pitchDetector.stopDetection();
    
    double score = ScoreCalculator.calculateScore(widget.selectedSong.midiNotes, recordedFrequencies);

    // --- SAVE TO HISTORY HERE ---
    HistoryService.addResult(widget.selectedSong.title, score);

    setState(() {
      isRecording = false;
      statusMessage = "Score: ${score.toStringAsFixed(1)}%";
    });

    if (!mounted) return;

    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Results"),
        content: Text("You scored ${score.toStringAsFixed(1)}%"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to song list
            }, 
            child: const Text("Back to Menu")
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              setState(() { currentIndex = 0; currentMidiNote = 0; statusMessage = "Ready"; });
            }, 
            child: const Text("Retry")
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    int targetNote = 0;
    if (currentIndex < widget.selectedSong.midiNotes.length) {
      targetNote = widget.selectedSong.midiNotes[currentIndex];
    }
    bool isCorrect = (targetNote == currentMidiNote);
    
    return Scaffold(
      appBar: AppBar(title: Text(widget.selectedSong.title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(statusMessage, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    const Text("Target", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 10),
                    CircleAvatar(
                      radius: 40, 
                      backgroundColor: Colors.grey.shade200, 
                      child: Text(MidiUtil.getName(targetNote), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text("You", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 10),
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: isRecording ? (isCorrect ? Colors.green.shade100 : Colors.red.shade100) : Colors.transparent,
                      child: Text(
                        MidiUtil.getName(currentMidiNote), 
                        style: TextStyle(
                          fontSize: 24, 
                          fontWeight: FontWeight.bold,
                          color: isRecording ? (isCorrect ? Colors.green : Colors.red) : Colors.black
                        )
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 50),
            if (!isRecording)
              ElevatedButton.icon(
                onPressed: startRecording,
                icon: const Icon(Icons.play_arrow),
                label: const Text("Start Recording"),
              )
            else
              const CircularProgressIndicator()
          ],
        ),
      ),
    );
  }
}