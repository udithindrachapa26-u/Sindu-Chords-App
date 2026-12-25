import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../utils/chord_transpose.dart';
import '../utils/metronome.dart';
import '../widgets/metronome_bar.dart';

class ViewSongScreen extends StatefulWidget {
  final Song song;

  const ViewSongScreen({super.key, required this.song});

  @override
  State<ViewSongScreen> createState() => _ViewSongScreenState();
}

class _ViewSongScreenState extends State<ViewSongScreen> {
  double fontSize = 16;
  int semitoneOffset = 0;

  final ScrollController _scrollController = ScrollController();
  Timer? _autoScrollTimer;
  bool isAutoScrolling = false;
  double scrollSpeed = 40; // pixels per second

  final Metronome _metronome = Metronome();
  bool showMetronome = false;

  bool get _isPhotoSong =>
      widget.song.imagePath.isNotEmpty && File(widget.song.imagePath).existsSync();

  void _toggleAutoScroll() {
    if (isAutoScrolling) {
      _autoScrollTimer?.cancel();
      setState(() => isAutoScrolling = false);
      return;
    }

    setState(() => isAutoScrolling = true);
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!_scrollController.hasClients) return;
      final maxScroll = _scrollController.position.maxScrollExtent;
      final next = _scrollController.offset + (scrollSpeed * 0.05);

      if (next >= maxScroll) {
        _scrollController.jumpTo(maxScroll);
        timer.cancel();
        setState(() => isAutoScrolling = false);
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  void _openFullScreenImage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImage(path: widget.song.imagePath),
      ),
    );
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    _metronome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPhoto = _isPhotoSong;
    final displayText =
        isPhoto ? '' : transposeText(widget.song.lyricsWithChords, semitoneOffset);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.song.title),
        actions: [
          IconButton(
            icon: Icon(showMetronome ? Icons.timer : Icons.timer_outlined),
            tooltip: 'Metronome & Rhythm Accompaniment',
            onPressed: () => setState(() => showMetronome = !showMetronome),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!isPhoto)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.text_fields, size: 18),
                  Expanded(
                    child: Slider(
                      min: 12,
                      max: 32,
                      value: fontSize,
                      onChanged: (v) => setState(() => fontSize = v),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!isPhoto)
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() => semitoneOffset--),
                        tooltip: 'Key adu karanna',
                      ),
                      Text(
                        'Key: ${semitoneOffset > 0 ? '+' : ''}$semitoneOffset',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => setState(() => semitoneOffset++),
                        tooltip: 'Key wadi karanna',
                      ),
                    ],
                  )
                else
                  const SizedBox(height: 48),
                IconButton(
                  icon: Icon(isAutoScrolling ? Icons.pause_circle : Icons.play_circle),
                  iconSize: 32,
                  color: Theme.of(context).colorScheme.primary,
                  onPressed: _toggleAutoScroll,
                  tooltip: isAutoScrolling ? 'Pause autoscroll' : 'Start autoscroll',
                ),
              ],
            ),
          ),
          if (isAutoScrolling || scrollSpeed != 40)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.speed, size: 18),
                  Expanded(
                    child: Slider(
                      min: 10,
                      max: 150,
                      value: scrollSpeed,
                      onChanged: (v) => setState(() => scrollSpeed = v),
                    ),
                  ),
                ],
              ),
            ),
          if (showMetronome) MetronomeBar(metronome: _metronome),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: isPhoto
                  ? GestureDetector(
                      onTap: _openFullScreenImage,
                      child: Image.file(
                        File(widget.song.imagePath),
                        width: double.infinity,
                        fit: BoxFit.fitWidth,
                      ),
                    )
                  : Text(
                      displayText,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: fontSize,
                        height: 1.5,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenImage extends StatelessWidget {
  final String path;

  const _FullScreenImage({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: Image.file(File(path)),
        ),
      ),
    );
  }
}