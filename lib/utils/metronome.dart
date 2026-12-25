import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../models/rhythm_pattern.dart';

enum MetronomeMode {
  metronome,
  rhythm,
}

class Metronome extends ChangeNotifier {
  // Tempo & Structure
  int _bpm = 100;
  int get bpm => _bpm;

  int _beatsPerBar = 4;
  int get beatsPerBar => _beatsPerBar;

  // Playback state
  bool _isRunning = false;
  bool get isRunning => _isRunning;

  bool _isPaused = false;
  bool get isPaused => _isPaused;

  bool get isPlaying => _isRunning && !_isPaused;

  int _currentBeat = 0;
  int get currentBeat => _currentBeat;

  int _currentStep = 0;
  int get currentStep => _currentStep;

  // Mode & Patterns
  MetronomeMode _mode = MetronomeMode.metronome;
  MetronomeMode get mode => _mode;

  List<RhythmPattern> get availablePatterns => RhythmPattern.allPatterns;
  late RhythmPattern _selectedPattern;
  RhythmPattern get selectedPattern => _selectedPattern;

  // Audio Engine: Pool of low-latency players for polyphonic & stutter-free playback
  static const int _poolSize = 8;
  final List<AudioPlayer> _players = [];
  int _playerIndex = 0;
  bool _ready = false;
  bool _disposed = false;

  // Timing engine
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  int _stepCounter = 0;

  // Tap tempo state
  final List<DateTime> _tapTimes = [];

  Metronome() {
    _selectedPattern = RhythmPattern.allPatterns.first;
  }

  Future<void> _initAudio() async {
    if (_ready || _disposed) return;
    for (int i = 0; i < _poolSize; i++) {
      final p = AudioPlayer();
      try {
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
      } catch (_) {
        // Fallback for platforms where lowLatency isn't supported
      }
      _players.add(p);
    }
    _ready = true;
  }

  void _playSound(DrumSound sound) {
    if (_disposed || _players.isEmpty) return;
    try {
      final player = _players[_playerIndex];
      _playerIndex = (_playerIndex + 1) % _players.length;
      player.play(AssetSource(sound.assetPath), mode: PlayerMode.lowLatency).catchError((_) {});
    } catch (_) {
      // Graceful error handling
    }
  }

  void _stopAllAudio() {
    for (final p in _players) {
      try {
        p.stop().catchError((_) {});
      } catch (_) {}
    }
  }

  Future<void> start() async {
    if (isPlaying || _disposed) return;
    await _initAudio();
    if (_disposed) return;

    _isRunning = true;
    _isPaused = false;
    _stepCounter = 0;
    _currentStep = 0;
    _currentBeat = 0;

    _stopwatch
      ..reset()
      ..start();

    notifyListeners();
    _tick();
  }

  void pause() {
    if (!_isRunning || _isPaused || _disposed) return;
    _timer?.cancel();
    _timer = null;
    _stopwatch.stop();
    _stopAllAudio();

    _isPaused = true;
    notifyListeners();
  }

  Future<void> resume() async {
    if (!_isRunning || !_isPaused || _disposed) return;
    await _initAudio();
    if (_disposed) return;

    _isPaused = false;
    _stopwatch
      ..reset()
      ..start();
    _stepCounter = 0;

    notifyListeners();
    _tick();
  }

  void togglePlayPause() {
    if (isPlaying) {
      pause();
    } else if (isPaused) {
      resume();
    } else {
      start();
    }
  }

  void stop() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    _stopwatch
      ..stop()
      ..reset();
    _stopAllAudio();

    _isRunning = false;
    _isPaused = false;
    _stepCounter = 0;
    _currentStep = 0;
    _currentBeat = 0;
    notifyListeners();
  }

  void _tick() {
    if (!_isRunning || _isPaused || _disposed) return;

    if (_mode == MetronomeMode.metronome) {
      // Metronome Mode: 1 tick per beat
      _currentBeat = _stepCounter % _beatsPerBar;
      _currentStep = _currentBeat;

      final isAccent = _currentBeat == 0;
      _playSound(isAccent ? DrumSound.clickAccent : DrumSound.clickNormal);
      notifyListeners();

      _stepCounter++;

      // Drift-free target microsecond calculation
      final beatMicros = (60000000 / _bpm).round();
      final targetMicros = _stepCounter * beatMicros;
      final delay = targetMicros - _stopwatch.elapsedMicroseconds;

      _timer = Timer(Duration(microseconds: math.max(0, delay)), _tick);
    } else {
      // Rhythm Beats Mode: subdivision per step
      final pattern = _selectedPattern;
      _currentStep = _stepCounter % pattern.stepsPerBar;
      _currentBeat = pattern.beatForStep(_currentStep);

      final sounds = pattern.soundsAt(_currentStep);
      for (final s in sounds) {
        _playSound(s);
      }
      notifyListeners();

      _stepCounter++;

      // Sub-beat interval calculation
      final stepMicros = (60000000 / _bpm / pattern.stepsPerBeat).round();
      final targetMicros = _stepCounter * stepMicros;
      final delay = targetMicros - _stopwatch.elapsedMicroseconds;

      _timer = Timer(Duration(microseconds: math.max(0, delay)), _tick);
    }
  }

  void setBpm(int value) {
    final clamped = math.max(40, math.min(240, value));
    if (_bpm == clamped) return;
    _bpm = clamped;

    if (isPlaying) {
      // Smooth tempo transition: reset reference point so next tick uses new tempo
      _stopwatch
        ..reset()
        ..start();
      _stepCounter = 0;
    }
    notifyListeners();
  }

  void changeBpmBy(int delta) {
    setBpm(_bpm + delta);
  }

  void tapTempo() {
    final now = DateTime.now();
    _tapTimes.removeWhere((t) => now.difference(t).inMilliseconds > 2500);
    _tapTimes.add(now);

    if (_tapTimes.length >= 2) {
      final intervals = <int>[];
      for (int i = 1; i < _tapTimes.length; i++) {
        intervals.add(_tapTimes[i].difference(_tapTimes[i - 1]).inMilliseconds);
      }
      final avgIntervalMs = intervals.reduce((a, b) => a + b) / intervals.length;
      if (avgIntervalMs > 0) {
        final calculatedBpm = (60000 / avgIntervalMs).round();
        setBpm(calculatedBpm);
      }
    }
  }

  void setBeatsPerBar(int value) {
    if (value < 2 || value > 6) return;
    _beatsPerBar = value;
    if (_currentBeat >= _beatsPerBar) _currentBeat = 0;
    notifyListeners();
  }

  void setMode(MetronomeMode newMode) {
    if (_mode == newMode) return;
    _mode = newMode;
    if (_mode == MetronomeMode.rhythm) {
      _beatsPerBar = _selectedPattern.beatsPerBar;
    }
    if (isPlaying) {
      _stopAllAudio();
      _stepCounter = 0;
      _currentStep = 0;
      _currentBeat = 0;
      _stopwatch
        ..reset()
        ..start();
    }
    notifyListeners();
  }

  void setPattern(RhythmPattern pattern) {
    if (_selectedPattern.id == pattern.id) return;
    _selectedPattern = pattern;
    _beatsPerBar = pattern.beatsPerBar;

    if (isPlaying) {
      _stopAllAudio();
      _stepCounter = 0;
      _currentStep = 0;
      _currentBeat = 0;
      _stopwatch
        ..reset()
        ..start();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _isRunning = false;
    _isPaused = false;
    _timer?.cancel();
    _stopwatch.stop();
    for (final p in _players) {
      p.dispose();
    }
    _players.clear();
    super.dispose();
  }
}