import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_demo_app/models/rhythm_pattern.dart';
import 'package:flutter_demo_app/utils/metronome.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RhythmPattern Model Tests', () {
    test('All 6 required rhythm patterns are defined', () {
      final patterns = RhythmPattern.allPatterns;
      expect(patterns.length, 6);

      final patternIds = patterns.map((p) => p.id).toSet();
      expect(patternIds, containsAll([
        'basic_4_4',
        'pop',
        'rock',
        'slow_rock',
        'waltz_3_4',
        'ballad_6_8',
      ]));
    });

    test('Basic 4/4 Beat has kick on 1 & 3, snare on 2 & 4', () {
      final p = RhythmPattern.allPatterns.firstWhere((p) => p.id == 'basic_4_4');
      expect(p.beatsPerBar, 4);
      expect(p.stepsPerBar, 8);
      expect(p.stepsPerBeat, 2.0);

      // Step 0 = Beat 1 downbeat -> Kick & Hi-hat
      final step0Sounds = p.soundsAt(0);
      expect(step0Sounds, contains(DrumSound.kick));
      expect(step0Sounds, contains(DrumSound.hihatClosed));

      // Step 2 = Beat 2 backbeat -> Snare & Hi-hat
      final step2Sounds = p.soundsAt(2);
      expect(step2Sounds, contains(DrumSound.snare));
      expect(step2Sounds, contains(DrumSound.hihatClosed));

      // Step 4 = Beat 3 -> Kick & Hi-hat
      final step4Sounds = p.soundsAt(4);
      expect(step4Sounds, contains(DrumSound.kick));

      // Step 6 = Beat 4 -> Snare
      final step6Sounds = p.soundsAt(6);
      expect(step6Sounds, contains(DrumSound.snare));
    });

    test('Waltz 3/4 has 3 beats and distinct sounds', () {
      final p = RhythmPattern.allPatterns.firstWhere((p) => p.id == 'waltz_3_4');
      expect(p.beatsPerBar, 3);
      expect(p.stepsPerBar, 6);
      expect(p.timeSignature, '3/4');

      // Beat 1 = Kick
      expect(p.soundsAt(0), contains(DrumSound.kick));
      // Beat 2 = Snare / Rimshot
      expect(p.soundsAt(2), contains(DrumSound.snare));
      // Beat 3 = Snare / Rimshot
      expect(p.soundsAt(4), contains(DrumSound.snare));
    });

    test('6/8 Ballad has 6 pulses with kick on 1 and snare on 4', () {
      final p = RhythmPattern.allPatterns.firstWhere((p) => p.id == 'ballad_6_8');
      expect(p.beatsPerBar, 6);
      expect(p.timeSignature, '6/8');

      expect(p.soundsAt(0), contains(DrumSound.kick));
      expect(p.soundsAt(3), contains(DrumSound.snare));
    });

    test('beatForStep calculates correct beat indices', () {
      final p4 = RhythmPattern.allPatterns.firstWhere((p) => p.id == 'basic_4_4');
      expect(p4.beatForStep(0), 0); // Beat 1
      expect(p4.beatForStep(1), 0); // Beat 1&
      expect(p4.beatForStep(2), 1); // Beat 2
      expect(p4.beatForStep(3), 1); // Beat 2&
      expect(p4.beatForStep(4), 2); // Beat 3
      expect(p4.beatForStep(6), 3); // Beat 4
    });
  });

  group('Metronome Unit Tests', () {
    late Metronome metronome;

    setUp(() {
      metronome = Metronome();
    });

    tearDown(() {
      metronome.dispose();
    });

    test('Initial defaults are correct', () {
      expect(metronome.bpm, 100);
      expect(metronome.beatsPerBar, 4);
      expect(metronome.isRunning, isFalse);
      expect(metronome.isPaused, isFalse);
      expect(metronome.isPlaying, isFalse);
      expect(metronome.currentBeat, 0);
      expect(metronome.mode, MetronomeMode.metronome);
    });

    test('BPM adjustment and clamping', () {
      metronome.setBpm(140);
      expect(metronome.bpm, 140);

      // Clamp max 240
      metronome.setBpm(300);
      expect(metronome.bpm, 240);

      // Clamp min 40
      metronome.setBpm(20);
      expect(metronome.bpm, 40);

      // Delta changes
      metronome.changeBpmBy(10);
      expect(metronome.bpm, 50);

      metronome.changeBpmBy(-5);
      expect(metronome.bpm, 45);
    });

    test('Beats per bar setting (2 to 6)', () {
      metronome.setBeatsPerBar(2);
      expect(metronome.beatsPerBar, 2);

      metronome.setBeatsPerBar(3);
      expect(metronome.beatsPerBar, 3);

      metronome.setBeatsPerBar(5);
      expect(metronome.beatsPerBar, 5);

      metronome.setBeatsPerBar(6);
      expect(metronome.beatsPerBar, 6);

      // Invalid values should be ignored
      metronome.setBeatsPerBar(1);
      expect(metronome.beatsPerBar, 6);

      metronome.setBeatsPerBar(7);
      expect(metronome.beatsPerBar, 6);
    });

    test('Mode switching and pattern selection', () {
      expect(metronome.mode, MetronomeMode.metronome);

      metronome.setMode(MetronomeMode.rhythm);
      expect(metronome.mode, MetronomeMode.rhythm);

      final waltz = metronome.availablePatterns.firstWhere((p) => p.id == 'waltz_3_4');
      metronome.setPattern(waltz);
      expect(metronome.selectedPattern.id, 'waltz_3_4');
      expect(metronome.beatsPerBar, 3);

      final ballad = metronome.availablePatterns.firstWhere((p) => p.id == 'ballad_6_8');
      metronome.setPattern(ballad);
      expect(metronome.selectedPattern.id, 'ballad_6_8');
      expect(metronome.beatsPerBar, 6);
    });

    test('Pause and Stop lifecycle transitions', () {
      expect(metronome.isPlaying, isFalse);

      metronome.pause();
      expect(metronome.isPaused, isFalse); // Cannot pause if not started

      metronome.stop();
      expect(metronome.isRunning, isFalse);
      expect(metronome.isPaused, isFalse);
      expect(metronome.currentBeat, 0);
    });
  });
}
