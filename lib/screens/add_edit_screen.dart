import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/song.dart';

class AddEditScreen extends StatefulWidget {
  final Song? song; // null nam = new song, thiyenawa nam = edit

  const AddEditScreen({super.key, this.song});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  late TextEditingController titleController;
  late TextEditingController lyricsController;
  late TextEditingController artistController;
  final ImagePicker _picker = ImagePicker();

  bool usePhoto = false;
  String? _existingImagePath; // app storage eke kalin save wela thiyena photo eka
  String? _newPickedPath; // aluthin select kala photo eka (save karanna kalin)
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.song?.title ?? '');
    lyricsController = TextEditingController(text: widget.song?.lyricsWithChords ?? '');
    artistController = TextEditingController(text: widget.song?.artist ?? '');

    final existing = widget.song?.imagePath ?? '';
    if (existing.isNotEmpty) {
      _existingImagePath = existing;
      usePhoto = true;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    lyricsController.dispose();
    artistController.dispose();
    super.dispose();
  }

  List<String> _existingArtists() {
    final box = Hive.box<Song>('songs');
    final artists = box.values
        .map((s) => s.artist.trim())
        .where((a) => a.isNotEmpty)
        .toSet()
        .toList();
    artists.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return artists;
  }

  Future<void> pickArtist() async {
    final artists = _existingArtists();
    if (artists.isEmpty) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: artists
              .map((a) => ListTile(
                    title: Text(a),
                    onTap: () => Navigator.pop(context, a),
                  ))
              .toList(),
        ),
      ),
    );

    if (selected != null) {
      setState(() => artistController.text = selected);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2400,
      );
      if (picked == null) return;
      setState(() => _newPickedPath = picked.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot select photos: $e')),
      );
    }
  }

  Future<String> _storeImage(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${dir.path}/song_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final fileName = sourcePath.split('/').last;
    final dot = fileName.lastIndexOf('.');
    final ext = dot > 0 ? fileName.substring(dot) : '.jpg';
    final newPath =
        '${imagesDir.path}/song_${DateTime.now().millisecondsSinceEpoch}$ext';

    await File(sourcePath).copy(newPath);
    return newPath;
  }

  Future<void> save() async {
    if (_saving) return;

    final title = titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Required song title!')),
      );
      return;
    }

    final hasPhoto = _newPickedPath != null || (_existingImagePath ?? '').isNotEmpty;
    if (usePhoto && !hasPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a photo!')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      String finalImagePath = '';
      if (usePhoto) {
        if (_newPickedPath != null) {
          finalImagePath = await _storeImage(_newPickedPath!);
        } else {
          finalImagePath = _existingImagePath ?? '';
        }
      }

      // purana photo eka wenas wenawanam / ain karanawanam delete karanna
      final oldPath = widget.song?.imagePath ?? '';
      if (oldPath.isNotEmpty && oldPath != finalImagePath) {
        final oldFile = File(oldPath);
        if (await oldFile.exists()) {
          await oldFile.delete();
        }
      }

      final box = Hive.box<Song>('songs');
      final artist = artistController.text.trim();

      if (widget.song == null) {
        await box.add(Song(
          title: title,
          lyricsWithChords: lyricsController.text,
          artist: artist,
          imagePath: finalImagePath,
        ));
      } else {
        widget.song!.title = title;
        widget.song!.lyricsWithChords = lyricsController.text;
        widget.song!.artist = artist;
        widget.song!.imagePath = finalImagePath;
        await widget.song!.save();
      }

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot save: $e')),
      );
    }
  }

  Widget _photoSection() {
    final previewPath = _newPickedPath ?? _existingImagePath;
    final hasPreview = previewPath != null &&
        previewPath.isNotEmpty &&
        File(previewPath).existsSync();

    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.black12),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasPreview
                ? Image.file(File(previewPath!), fit: BoxFit.contain)
                : const Center(
                    child: Text('Need the photo of the chord sheet'),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingArtists = _existingArtists().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.song == null ? 'Add Song' : 'Edit Song'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saving ? null : save,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Song title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: artistController,
              decoration: InputDecoration(
                labelText: 'Artist',
                prefixIcon: const Icon(Icons.person),
                suffixIcon: hasExistingArtists
                    ? IconButton(
                        icon: const Icon(Icons.arrow_drop_down),
                        onPressed: pickArtist,
                        tooltip: 'Select existing artist',
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.text_fields),
                  label: Text('Type'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.photo_outlined),
                  label: Text('Photo'),
                ),
              ],
              selected: {usePhoto},
              onSelectionChanged: (s) => setState(() => usePhoto = s.first),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: usePhoto
                  ? _photoSection()
                  : TextField(
                      controller: lyricsController,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(fontFamily: 'monospace'),
                      decoration: const InputDecoration(
                        labelText: 'Lyrics + chords',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}