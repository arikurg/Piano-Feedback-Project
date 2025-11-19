import 'dart:async';
import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter_pitch_detection/flutter_pitch_detection.dart';
import 'dart:core';

// Add list of song below here later to reference(First 8 eight notes are empty to leave 4 beats of rest at the beginning of recordings)
var referenceFrequencies = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0,
                            48, 48, 50, 50, 52, 52, 53, 53,
                            55, 55, 55, 55, 52, 52, 52, 52,
                            55, 55, 52, 52, 48, 48, 52, 52,
                            43, 43, 43, 43, 43, 43, 43, 43,
                            48, 48, 50, 50, 52, 52, 48, 48,
                            50, 50, 52, 52, 53, 53, 50, 50,
                            55, 55, 53, 53, 52, 52, 50, 50,
                            48, 48, 48, 48, 48, 48, 48, 48];
// Also add associated list of finger numbers (1 - thumb, 5 - pinky)
var referenceFingerings = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0,
                            1, 1, 2, 2, 3, 3, 4, 4,
                            5, 5, 5, 5, 3, 3, 3, 3,
                            5, 5, 4, 4, 3, 3, 5, 5,
                            1, 1, 1, 1, 1, 1, 1, 1,
                            2, 2, 3, 3, 4, 4, 1, 1,
                            2, 2, 3, 3, 4, 4, 2, 2,
                            5, 5, 4, 4, 3, 3, 2, 2,
                            1, 1, 1, 1, 1, 1, 1, 1];

var recordedFrequencies;

int BPM = 100;

void main() async {
  // Create list of recorded frequencies
  recordedFrequencies = List.filled(referenceFingerings.length, 0);
  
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
  // Pitch detector
  final pitchDetector = FlutterPitchDetection();

  int midiNote = 0;

  bool isRecording = false;

  final stopwatch = Stopwatch();
  int targetIndex = 0;
  double eightNoteMS = 1000 / (BPM / 60) / 2;

  @override
  void initState() {
    super.initState();
  }

  // Function to get MIDI note from the recording
  void startRecording() async {
    targetIndex = 0;
    try {
      await pitchDetector.startDetection();
    } catch (e) {
      debugPrint("Start Recording Error: $e");
    }
    stopwatch.start();

    // Setup for the tempo as for some reason going straight into the recording makes the stopwatch immediate
    while (targetIndex < 5) {
      if (stopwatch.elapsedMilliseconds >= (eightNoteMS).round()) {
        targetIndex++;
        stopwatch.reset();
      }
      if (stopwatch.elapsedMilliseconds > (eightNoteMS).round()) {
        stopwatch.reset();
      }
    }
    targetIndex = 0;
    stopwatch.stop();
    stopwatch.reset();

    stopwatch.start();
    while (targetIndex < referenceFrequencies.length) {
      // Most of this function is copied from the flutter_pitch_detection documentation
      try {
        
        if (stopwatch.elapsedMilliseconds >= (eightNoteMS).round()) {
          recordedFrequencies[targetIndex] = midiNote;
          targetIndex = targetIndex + 1;
          if (stopwatch.elapsedMilliseconds > (eightNoteMS).round()) {
            stopwatch.reset();
          }
        }

        if (stopwatch.elapsedMilliseconds > (eightNoteMS).round()) {
          targetIndex++;
          stopwatch.reset();
        }

        int newMidiNote = await pitchDetector.getMidiNote();
        setState(() {
          if (newMidiNote < 0) {
            midiNote = 0;
          } else {
            midiNote = newMidiNote;
          }
        });
 
      } catch (e) {
        debugPrint("Start Recording Error: $e");
      }
    }
    stopwatch.stop();
    try {
      await _pitchSubscription?.cancel();
      _pitchSubscription = null;

      await pitchDetector.stopDetection();
      setState(() {
        isRecording = false;
      });
    }
    catch (e) {
      debugPrint("Stop Recording Error: $e");
    }
    print(recordedFrequencies);
  }

  // Debugging button to start recording the audio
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
              Text("Current Index: $targetIndex", style: TextStyle(fontSize: 20)),
              Text("", style: TextStyle(fontSize:18)),
              Text("Midi Note: $midiNote", style: TextStyle(fontSize: 18)),
              !isRecording ? _startButton(size) : Text("Blank"),
            ],
          ),
        ),
      ),
    );
  }
}
