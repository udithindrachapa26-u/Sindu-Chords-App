import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

Uint8List createWav(List<double> samples, int sampleRate) {
  final numSamples = samples.length;
  final byteRate = sampleRate * 2; // 16-bit mono = 2 bytes per sample
  final blockAlign = 2;
  final subChunk2Size = numSamples * 2;
  final chunkSize = 36 + subChunk2Size;

  final buffer = BytesBuilder();

  // RIFF header
  buffer.add('RIFF'.codeUnits);
  buffer.add(_int32(chunkSize));
  buffer.add('WAVE'.codeUnits);

  // fmt subchunk
  buffer.add('fmt '.codeUnits);
  buffer.add(_int32(16)); // Subchunk1Size for PCM
  buffer.add(_int16(1)); // AudioFormat 1 = PCM
  buffer.add(_int16(1)); // NumChannels = 1 (mono)
  buffer.add(_int32(sampleRate));
  buffer.add(_int32(byteRate));
  buffer.add(_int16(blockAlign));
  buffer.add(_int16(16)); // BitsPerSample = 16

  // data subchunk
  buffer.add('data'.codeUnits);
  buffer.add(_int32(subChunk2Size));

  for (final s in samples) {
    // Clamp sample between -1.0 and 1.0
    final clamped = math.max(-1.0, math.min(1.0, s));
    final sample16 = (clamped * 32767).round();
    buffer.add(_int16(sample16));
  }

  return buffer.toBytes();
}

List<int> _int16(int value) {
  final b = ByteData(2)..setInt16(0, value, Endian.little);
  return b.buffer.asUint8List();
}

List<int> _int32(int value) {
  final b = ByteData(4)..setInt32(0, value, Endian.little);
  return b.buffer.asUint8List();
}

List<double> generateMetronomeHigh(int sampleRate) {
  final duration = 0.06; // 60ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    final env = math.exp(-t * 65);
    final tone = 0.7 * math.sin(2 * math.pi * 2200 * t) +
                 0.3 * math.sin(2 * math.pi * 3300 * t);
    list[i] = tone * env;
  }
  return list;
}

List<double> generateMetronomeLow(int sampleRate) {
  final duration = 0.05; // 50ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    final env = math.exp(-t * 80);
    final tone = 0.75 * math.sin(2 * math.pi * 1200 * t) +
                 0.25 * math.sin(2 * math.pi * 1800 * t);
    list[i] = tone * env;
  }
  return list;
}

List<double> generateKick(int sampleRate) {
  final duration = 0.22; // 220ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  double phase = 0;
  final random = math.Random(42);

  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    // Pitch drops from 150 Hz to 45 Hz rapidly
    final freq = 45 + 105 * math.exp(-t * 30);
    phase += 2 * math.pi * freq / sampleRate;

    // Amplitude envelope: instant attack, punchy decay
    final env = math.exp(-t * 14);

    // Click transient at start (first 5ms)
    final click = (t < 0.006) ? (random.nextDouble() * 2 - 1) * math.exp(-t * 800) * 0.4 : 0.0;

    // Slight soft overdrive for punch
    final raw = math.sin(phase) + click;
    final shaped = _tanh(raw * 1.3);

    list[i] = shaped * env;
  }
  return list;
}

List<double> generateSnare(int sampleRate) {
  final duration = 0.18; // 180ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  final random = math.Random(123);
  double tonePhase = 0;

  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    // Snare body tone (180Hz drop to 130Hz)
    final freq = 130 + 50 * math.exp(-t * 40);
    tonePhase += 2 * math.pi * freq / sampleRate;
    final bodyEnv = math.exp(-t * 28);
    final body = math.sin(tonePhase) * bodyEnv * 0.5;

    // Snare wires noise burst
    final noise = (random.nextDouble() * 2 - 1);
    final noiseEnv = math.exp(-t * 18);
    final wire = noise * noiseEnv * 0.7;

    // Click snap at the very onset
    final snap = (t < 0.004) ? (random.nextDouble() * 2 - 1) * 0.4 : 0.0;

    list[i] = math.max(-1.0, math.min(1.0, body + wire + snap));
  }
  return list;
}

List<double> generateHiHatClosed(int sampleRate) {
  final duration = 0.06; // 60ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  final random = math.Random(777);

  // Highpass filtered noise
  double lastSample = 0;
  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    final rawNoise = random.nextDouble() * 2 - 1;
    // High-pass filter: y[n] = x[n] - x[n-1] + 0.95 * y[n-1]
    final filtered = rawNoise - lastSample;
    lastSample = rawNoise;

    // Fast decay
    final env = math.exp(-t * 85);
    list[i] = filtered * env * 0.8;
  }
  return list;
}

List<double> generateHiHatOpen(int sampleRate) {
  final duration = 0.30; // 300ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  final random = math.Random(888);

  double lastSample = 0;
  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    final rawNoise = random.nextDouble() * 2 - 1;
    final filtered = rawNoise - lastSample;
    lastSample = rawNoise;

    // Resonant metallic ring
    final metallic = 0.2 * math.sin(2 * math.pi * 5800 * t) +
                     0.15 * math.sin(2 * math.pi * 8200 * t);

    // Medium decay
    final env = math.exp(-t * 12);
    list[i] = (filtered * 0.65 + metallic) * env;
  }
  return list;
}

List<double> generateRimshot(int sampleRate) {
  final duration = 0.08; // 80ms
  final count = (sampleRate * duration).round();
  final list = List<double>.filled(count, 0.0);
  final random = math.Random(999);

  for (int i = 0; i < count; i++) {
    final t = i / sampleRate;
    final env = math.exp(-t * 60);
    final stick = 0.7 * math.sin(2 * math.pi * 1700 * t) +
                  0.3 * math.sin(2 * math.pi * 2600 * t);
    final click = (t < 0.003) ? (random.nextDouble() * 2 - 1) * 0.5 : 0.0;
    list[i] = (stick + click) * env;
  }
  return list;
}

extension MathTanh on math.Random {
  // empty
}

double _tanh(double x) {
  if (x > 20) return 1.0;
  if (x < -20) return -1.0;
  final e1 = math.exp(x);
  final e2 = math.exp(-x);
  return (e1 - e2) / (e1 + e2);
}

void main() {
  const sampleRate = 44100;
  final soundsDir = Directory('assets/sounds');
  if (!soundsDir.existsSync()) {
    soundsDir.createSync(recursive: true);
  }

  final files = <String, List<double>>{
    'click_accent.wav': generateMetronomeHigh(sampleRate),
    'click.wav': generateMetronomeLow(sampleRate),
    'drum_kick.wav': generateKick(sampleRate),
    'drum_snare.wav': generateSnare(sampleRate),
    'drum_hihat_closed.wav': generateHiHatClosed(sampleRate),
    'drum_hihat_open.wav': generateHiHatOpen(sampleRate),
    'drum_rimshot.wav': generateRimshot(sampleRate),
  };

  for (final entry in files.entries) {
    final wavBytes = createWav(entry.value, sampleRate);
    final file = File('assets/sounds/${entry.key}');
    file.writeAsBytesSync(wavBytes);
    stdout.writeln('Generated ${entry.key}: ${wavBytes.length} bytes');
  }
}
