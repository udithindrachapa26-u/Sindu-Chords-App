import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_demo_app/utils/metronome.dart';
import 'package:flutter_demo_app/widgets/metronome_bar.dart';

void main() {
  testWidgets('MetronomeBar widget smoke test', (WidgetTester tester) async {
    final metronome = Metronome();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MetronomeBar(metronome: metronome),
        ),
      ),
    );

    // Initial BPM
    expect(find.text('100'), findsOneWidget);
    expect(find.text('BPM'), findsOneWidget);
    expect(find.text('Metronome'), findsOneWidget);
    expect(find.text('Rhythm Beats'), findsOneWidget);

    // Tap +1 button
    await tester.tap(find.text('+1'));
    await tester.pump();
    expect(find.text('101'), findsOneWidget);

    // Switch to Rhythm Beats
    await tester.tap(find.text('Rhythm Beats'));
    await tester.pump();
    expect(find.text('Drum Patterns:'), findsOneWidget);
    expect(find.text('Basic 4/4 Beat'), findsOneWidget);

    metronome.dispose();
  });
}
