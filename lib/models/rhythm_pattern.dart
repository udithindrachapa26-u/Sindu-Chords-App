import 'package:flutter/material.dart';

enum DrumSound {
  clickAccent('sounds/click_accent.wav'),
  clickNormal('sounds/click.wav'),
  kick('sounds/drum_kick.wav'),
  snare('sounds/drum_snare.wav'),
  hihatClosed('sounds/drum_hihat_closed.wav'),
  hihatOpen('sounds/drum_hihat_open.wav'),
  rimshot('sounds/drum_rimshot.wav');

  final String assetPath;
  const DrumSound(this.assetPath);
}

class RhythmPattern {
  final String id;
  final String name;
  final String timeSignature;
  final int beatsPerBar;
  final int stepsPerBar;
  final double stepsPerBeat;
  final int defaultBpm;
  final String description;
  final IconData icon;
  final Map<DrumSound, List<bool>> tracks;

  const RhythmPattern({
    required this.id,
    required this.name,
    required this.timeSignature,
    required this.beatsPerBar,
    required this.stepsPerBar,
    required this.stepsPerBeat,
    required this.defaultBpm,
    required this.description,
    required this.icon,
    required this.tracks,
  });

  /// Returns the drum sounds that should trigger at [step].
  List<DrumSound> soundsAt(int step) {
    if (step < 0 || step >= stepsPerBar) return const [];
    final list = <DrumSound>[];
    tracks.forEach((sound, steps) {
      if (step < steps.length && steps[step]) {
        list.add(sound);
      }
    });
    return list;
  }

  /// Calculates which beat (0-indexed) the current step corresponds to.
  int beatForStep(int step) {
    if (stepsPerBeat <= 0) return 0;
    return (step / stepsPerBeat).floor() % beatsPerBar;
  }

  // Pre-configured royalty-free rhythm patterns specifically crafted for guitar accompaniment
  static final List<RhythmPattern> allPatterns = [
    // 1. Basic 4/4 Beat (8 steps = 8th note resolution)
    RhythmPattern(
      id: 'basic_4_4',
      name: 'Basic 4/4 Beat',
      timeSignature: '4/4',
      beatsPerBar: 4,
      stepsPerBar: 8,
      stepsPerBeat: 2.0,
      defaultBpm: 100,
      description: 'Classic steady rhythm with kick on 1 & 3, snare on 2 & 4.',
      icon: Icons.music_note,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, true,  false, false, false],
        DrumSound.snare:       [false, false, true,  false, false, false, true,  false],
        DrumSound.hihatClosed: [true,  true,  true,  true,  true,  true,  true,  false],
        DrumSound.hihatOpen:   [false, false, false, false, false, false, false, true],
      },
    ),

    // 2. Pop (16 steps = 16th note syncopated groove)
    RhythmPattern(
      id: 'pop',
      name: 'Pop',
      timeSignature: '4/4',
      beatsPerBar: 4,
      stepsPerBar: 16,
      stepsPerBeat: 4.0,
      defaultBpm: 112,
      description: 'Upbeat groove with syncopated kick accents and crisp snare.',
      icon: Icons.equalizer,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, false, false, true,  false,
                                true,  false, true,  false, false, false, false, false],
        DrumSound.snare:       [false, false, false, false, true,  false, false, false,
                                false, false, false, false, true,  false, false, false],
        DrumSound.hihatClosed: [true,  false, true,  false, true,  false, true,  false,
                                true,  false, true,  false, true,  false, false, false],
        DrumSound.hihatOpen:   [false, false, false, false, false, false, false, false,
                                false, false, false, false, false, false, true,  false],
      },
    ),

    // 3. Rock (8 steps = driving 8th notes)
    RhythmPattern(
      id: 'rock',
      name: 'Rock',
      timeSignature: '4/4',
      beatsPerBar: 4,
      stepsPerBar: 8,
      stepsPerBeat: 2.0,
      defaultBpm: 120,
      description: 'Driving rock beat with punchy kick, solid backbeat, and driving hats.',
      icon: Icons.flash_on,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, true,  true,  false, false],
        DrumSound.snare:       [false, false, true,  false, false, false, true,  false],
        DrumSound.hihatClosed: [true,  true,  true,  true,  true,  true,  true,  true],
      },
    ),

    // 4. Slow Rock (12 steps = 4 beats x 3 triplets)
    RhythmPattern(
      id: 'slow_rock',
      name: 'Slow Rock',
      timeSignature: '12/8',
      beatsPerBar: 4,
      stepsPerBar: 12,
      stepsPerBeat: 3.0,
      defaultBpm: 68,
      description: 'Slow blues / rock ballad triplet groove with acoustic snare & rimshot.',
      icon: Icons.waves,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, false, false, true,  true,  false, false, false, false],
        DrumSound.snare:       [false, false, false, true,  false, false, false, false, false, true,  false, false],
        DrumSound.hihatClosed: [true,  true,  true,  true,  true,  true,  true,  true,  true,  true,  true,  false],
        DrumSound.hihatOpen:   [false, false, false, false, false, false, false, false, false, false, false, true],
      },
    ),

    // 5. Waltz (3/4) (6 steps = 3 beats x 2 eighths)
    RhythmPattern(
      id: 'waltz_3_4',
      name: 'Waltz (3/4)',
      timeSignature: '3/4',
      beatsPerBar: 3,
      stepsPerBar: 6,
      stepsPerBeat: 2.0,
      defaultBpm: 88,
      description: 'Traditional 3/4 waltz rhythm with bass on 1 and acoustic taps on 2 & 3.',
      icon: Icons.filter_vintage,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, false, false],
        DrumSound.snare:       [false, false, true,  false, true,  false],
        DrumSound.rimshot:     [false, false, true,  false, true,  false],
        DrumSound.hihatClosed: [true,  true,  true,  true,  true,  true],
      },
    ),

    // 6. 6/8 Ballad (6 steps = compound duple)
    RhythmPattern(
      id: 'ballad_6_8',
      name: '6/8 Ballad',
      timeSignature: '6/8',
      beatsPerBar: 6,
      stepsPerBar: 6,
      stepsPerBeat: 1.0,
      defaultBpm: 64,
      description: 'Gentle 6/8 ballad pulse, ideal for fingerpicking and acoustic songs.',
      icon: Icons.favorite,
      tracks: {
        DrumSound.kick:        [true,  false, false, false, false, false],
        DrumSound.snare:       [false, false, false, true,  false, false],
        DrumSound.rimshot:     [false, false, false, true,  false, false],
        DrumSound.hihatClosed: [true,  true,  true,  true,  true,  true],
      },
    ),
  ];
}
