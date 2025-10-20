import 'package:flutter/material.dart';
import 'package:flutter_detect_pitch/flutter_detect_pitch.dart';
import 'dart:core';

// int to store song length
int songLengthInEights = 100;
// Add list of song below here later to reference(First 8 eight notes are empty to leave 4 beats of rest at the beginning of recordings)
var referenceFrequencies = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0];
// Also add associated list of finger numbers (1 - thumb, 5 - pinky)
var referenceFingerings = [0, 0, 0, 0, 0, 0, 0, 0,
                            0, 0, 0, 0, 0, 0, 0, 0];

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

  // Method to record frequency(Must test)
  @override
  void initState() {
    super.initState();
    IosPitchDetector.pitchStream.listen((frequency) {
      _frequency = frequency;
    });
  }

  // Method to return frequency as text
  @override
  Widget build(BuildContext context) {
    return Text('$_frequency');
  }
}
