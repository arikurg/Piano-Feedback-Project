import 'dart:async';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_pitch_detection/flutter_pitch_detection.dart';
import 'dart:core';

// int to store song length
int songLengthInEights = 100;
// Add list of song below here later to reference(First 8 eight notes are empty to leave 4 beats of rest at the beginning of recordings)
var referenceFrequencies = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0];
// Also add associated list of finger numbers (1 - thumb, 5 - pinky)
var referenceFingerings = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0];

// Pitch detector
final pitchDetector = FlutterPitchDetection();



void main() {
  // Create list of recorded frequencies
  var recordedFrequencies = List.filled(songLengthInEights, 0.0);
  
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    /*return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Hello World!'),
        ),
      ),
    );*/
    return MaterialApp(home: PitchDetectionPage());
  }
}

// Page to display current pitch within last 100ms
class PitchDetectionPage extends StatefulWidget {
  const PitchDetectionPage({super.key});
  
  @override
  State<PitchDetectionPage> createState() => PitchDetectionState();
  
}

// Class to get and display current pitch within 100 ms
class PitchDetectionState extends State<PitchDetectionPage> {
  double? _frequency;

  StreamSubscription<Map<String, dynamic>>? _pitchSubscription;

  // Constants copied from flutter_pitch_detection documentation
  String note = "";
  int midiNote = 0;
  double frequency = 0;
  String noteOctave = "";
  int octave = 0;
  double toleranceCents = 0.6;
  bool isRecording = false;
  bool isOnPitch = false;
  int accuracy = 0;
  double volume = 0;
  double volumeDbFS = 0;
  Uint8List? pcmData;
  List<double>? streamData;
  double pitchDeviation = 0;
  // End of copies

  @override
  void initState() {
    super.initState();
  }

  void startRecording() async {
    // Most of this function is copied from the flutter_pitch_detection documentation
    if (!isRecording) {
      try {
        await pitchDetector.startDetection();

        setState(() {
          isRecording = true;
        });

        pitchDetector.setParameters(
          toleranceCents: 0.6,
          bufferSize: 8196,
          sampleRate: 44100,
          minPrecision: 0.8,
          a4Reference: 440.0,
        );

        _pitchSubscription = pitchDetector.onPitchDetected.listen((data) async {
          final stream = await pitchDetector.getRawDataFromStream();
          final pcm = await pitchDetector.getRawPcmDataFromStream();

          setState(() {
            noteOctave = data['noteOctave'] ?? "";
            note = data['note'] ?? "";
            octave = data['octave'] ?? 0;
            midiNote = data['midiNote'] ?? 0;
            frequency = data['frequency'] ?? 0;

            accuracy = data['accuracy'] ?? 0;
            pitchDeviation = data['pitchDeviation'] ?? 0;
            isOnPitch = data['isOnPitch'] ?? false;
            volume = data['volume'] ?? 0;
            volumeDbFS = data['volumeDbFS'] ?? 0;

            streamData = stream;
            pcmData = pcm;
          });
        });

      } catch (e) {
        debugPrint("Start Recording Error: $e");
      }
    }
  }

  Widget _startButton(Size size) {
    return SizedBox (
      height: size.height * 0.1,
      width: size.width * 0.1,
      child: IconButton(
        onPressed: startRecording,
        icon: Icon(Icons.play_arrow_rounded, color: Colors.black,)
      ),
    );
  }

  // Method to return frequency as text
  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Pitch detector')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text("Pitch: $noteOctave", style: TextStyle(fontSize: 20)),
              Text("Note: $note", style: TextStyle(fontSize:18)),
              Text("Octave: $octave", style: TextStyle(fontSize: 18)),
              Text("Midi Note: $midiNote", style: TextStyle(fontSize: 18)),
              !isRecording ? _startButton(size) : Text("Blank"),
            ],
          ),
        ),
      ),
    );
  }
}
