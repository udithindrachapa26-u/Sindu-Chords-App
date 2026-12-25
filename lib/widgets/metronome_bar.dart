import 'package:flutter/material.dart';
import '../utils/metronome.dart';

class MetronomeBar extends StatefulWidget {
  final Metronome metronome;
  final bool initiallyExpanded;

  const MetronomeBar({
    super.key,
    required this.metronome,
    this.initiallyExpanded = true,
  });

  @override
  State<MetronomeBar> createState() => _MetronomeBarState();
}

class _MetronomeBarState extends State<MetronomeBar> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  String _getTempoName(int bpm) {
    if (bpm < 60) return 'Largo';
    if (bpm < 76) return 'Adagio';
    if (bpm < 108) return 'Andante';
    if (bpm < 120) return 'Moderato';
    if (bpm < 168) return 'Allegro';
    return 'Presto';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.metronome,
      builder: (context, _) {
        final m = widget.metronome;
        final isRhythm = m.mode == MetronomeMode.rhythm;

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.15), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Row 1: Mode Switcher, Expand/Collapse
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 6),
                child: Row(
                  children: [
                    // Mode selector pills
                    Container(
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildModeTab(
                            title: 'Metronome',
                            icon: Icons.timer_outlined,
                            isSelected: !isRhythm,
                            onTap: () => m.setMode(MetronomeMode.metronome),
                            scheme: scheme,
                          ),
                          _buildModeTab(
                            title: 'Rhythm Beats',
                            icon: Icons.album_outlined,
                            isSelected: isRhythm,
                            onTap: () => m.setMode(MetronomeMode.rhythm),
                            scheme: scheme,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Expand / collapse button
                    IconButton(
                      iconSize: 22,
                      tooltip: _expanded ? 'Minimize' : 'Expand controls',
                      icon: Icon(_expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded),
                      onPressed: () => setState(() => _expanded = !_expanded),
                    ),
                  ],
                ),
              ),

              // Row 2: Status, Play/Pause/Stop, Time Signature
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(
                  children: [
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: m.isPlaying
                            ? Colors.green.withValues(alpha: 0.12)
                            : (m.isPaused
                                ? Colors.orange.withValues(alpha: 0.12)
                                : Colors.grey.withValues(alpha: 0.1)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: m.isPlaying
                                  ? Colors.green.shade600
                                  : (m.isPaused ? Colors.orange.shade700 : Colors.grey.shade500),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            m.isPlaying ? 'PLAYING' : (m.isPaused ? 'PAUSED' : 'STOPPED'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: m.isPlaying
                                  ? Colors.green.shade800
                                  : (m.isPaused ? Colors.orange.shade800 : Colors.grey.shade700),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Play/Pause button
                    IconButton.filled(
                      iconSize: 20,
                      tooltip: m.isPlaying ? 'Pause' : 'Play',
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      icon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(m.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18),
                          const SizedBox(width: 4),
                          Text(m.isPlaying ? 'PAUSE' : 'PLAY', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      onPressed: m.togglePlayPause,
                    ),
                    const SizedBox(width: 8),

                    // Stop button
                    IconButton.filledTonal(
                      iconSize: 18,
                      tooltip: 'Stop',
                      style: IconButton.styleFrom(
                        backgroundColor: m.isRunning
                            ? Colors.red.withValues(alpha: 0.12)
                            : Colors.grey.withValues(alpha: 0.12),
                        foregroundColor: m.isRunning ? Colors.red.shade700 : Colors.grey.shade600,
                        padding: const EdgeInsets.all(8),
                      ),
                      icon: const Icon(Icons.stop_rounded),
                      onPressed: m.isRunning ? m.stop : null,
                    ),
                    const Spacer(),

                    // Time signature tag
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isRhythm ? m.selectedPattern.timeSignature : '${m.beatsPerBar}/4',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Row 3: Beat Indicator Dots
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: List.generate(m.beatsPerBar, (i) {
                    final isActive = m.isPlaying && i == m.currentBeat;
                    final isAccent = i == 0;
                    final color = isActive
                        ? (isAccent ? const Color(0xFFFF5252) : scheme.primary)
                        : Colors.grey.shade300;

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOutQuad,
                      width: isActive ? 24 : 16,
                      height: isActive ? 24 : 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: isActive ? Colors.white : Colors.grey.shade600,
                            fontSize: isActive ? 12 : 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // Expanded Controls
              if (_expanded) ...[
                const Divider(height: 16, thickness: 0.6),

                // BPM Display & Controls
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      // Large BPM readout
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${m.bpm}',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: scheme.primary,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'BPM',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _getTempoName(m.bpm),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 10),

                      // -5 / -1 buttons
                      _buildBpmBtn(label: '-5', onPressed: () => m.changeBpmBy(-5)),
                      _buildBpmBtn(label: '-1', onPressed: () => m.changeBpmBy(-1)),

                      // Slider
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                          ),
                          child: Slider(
                            min: 40,
                            max: 220,
                            value: m.bpm.toDouble(),
                            onChanged: (v) => m.setBpm(v.round()),
                          ),
                        ),
                      ),

                      // +1 / +5 buttons
                      _buildBpmBtn(label: '+1', onPressed: () => m.changeBpmBy(1)),
                      _buildBpmBtn(label: '+5', onPressed: () => m.changeBpmBy(5)),

                      const SizedBox(width: 4),

                      // Tap Tempo Button
                      ElevatedButton(
                        onPressed: m.tapTempo,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: scheme.primary.withValues(alpha: 0.1),
                          foregroundColor: scheme.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.touch_app_rounded, size: 16),
                            Text('TAP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Mode-Specific Section
                if (!isRhythm)
                  // METRONOME SECTION: Beats per Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                    child: Row(
                      children: [
                        const Text(
                          'Beats per bar:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            style: SegmentedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              selectedBackgroundColor: scheme.primary,
                              selectedForegroundColor: Colors.white,
                            ),
                            segments: const [
                              ButtonSegment(value: 2, label: Text('2')),
                              ButtonSegment(value: 3, label: Text('3')),
                              ButtonSegment(value: 4, label: Text('4')),
                              ButtonSegment(value: 5, label: Text('5')),
                              ButtonSegment(value: 6, label: Text('6')),
                            ],
                            selected: {m.beatsPerBar},
                            onSelectionChanged: (s) => m.setBeatsPerBar(s.first),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  // RHYTHM BEATS SECTION: Drum Patterns Selector
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Drum Patterns:',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                m.selectedPattern.description,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 88,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: m.availablePatterns.length,
                            separatorBuilder: (context, index) => const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final pattern = m.availablePatterns[index];
                              final isSelected = pattern.id == m.selectedPattern.id;

                              return InkWell(
                                onTap: () => m.setPattern(pattern),
                                borderRadius: BorderRadius.circular(14),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 136,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? scheme.primary.withValues(alpha: 0.12)
                                        : Colors.grey.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected ? scheme.primary : Colors.grey.withValues(alpha: 0.2),
                                      width: isSelected ? 1.8 : 1.0,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            pattern.icon,
                                            size: 16,
                                            color: isSelected ? scheme.primary : Colors.grey.shade700,
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? scheme.primary
                                                  : Colors.grey.shade300,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              pattern.timeSignature,
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold,
                                                color: isSelected ? Colors.white : Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        pattern.name,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                          color: isSelected ? scheme.primary : Colors.black87,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Default: ${pattern.defaultBpm} BPM',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeTab({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme scheme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? scheme.primary : Colors.grey.shade600,
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? scheme.primary : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBpmBtn({required String label, required VoidCallback onPressed}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.all(4),
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        icon: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        onPressed: onPressed,
      ),
    );
  }
}