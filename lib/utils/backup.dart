import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import '../models/song.dart';

Future<String> _saveImageBytes(List<int> bytes) async {
  final dir = await getApplicationDocumentsDirectory();
  final imagesDir = Directory('${dir.path}/song_images');
  if (!await imagesDir.exists()) {
    await imagesDir.create(recursive: true);
  }
  final path =
      '${imagesDir.path}/song_${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(path).writeAsBytes(bytes);
  return path;
}

Future<void> exportSongs(BuildContext context, Box<Song> box) async {
  if (box.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No songs to backup')),
    );
    return;
  }

  try {
    final songsList = <Map<String, dynamic>>[];

    for (final s in box.values) {
      String? imageBase64;
      if (s.imagePath.isNotEmpty) {
        final f = File(s.imagePath);
        if (await f.exists()) {
          imageBase64 = base64Encode(await f.readAsBytes());
        }
      }

      songsList.add({
        'title': s.title,
        'artist': s.artist,
        'lyricsWithChords': s.lyricsWithChords,
        'isFavorite': s.isFavorite,
        if (imageBase64 != null) 'imageBase64': imageBase64,
      });
    }

    final jsonStr = const JsonEncoder.withIndent('  ').convert(songsList);

    final outputUri = await FilePicker.saveFile(
      dialogTitle: 'To save backup',
      fileName: 'sindu_chords_backup.json',
      bytes: Uint8List.fromList(utf8.encode(jsonStr)),
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(outputUri != null ? 'Backup is saved!' : 'Cancelled')),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export fail unaa: $e')),
    );
  }
}

Future<void> importSongs(BuildContext context, Box<Song> box) async {
  try {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (files.isEmpty || files.first.path == null) return;

    final file = File(files.first.path!);
    final content = await file.readAsString();
    final data = jsonDecode(content) as List;

    int count = 0;
    for (final item in data) {
      final map = item as Map<String, dynamic>;
      final title = (map['title'] as String?)?.trim() ?? '';
      if (title.isEmpty) continue;

      String imagePath = '';
      final b64 = map['imageBase64'] as String?;
      if (b64 != null && b64.isNotEmpty) {
        imagePath = await _saveImageBytes(base64Decode(b64));
      }

      await box.add(Song(
        title: title,
        artist: (map['artist'] as String?) ?? '',
        lyricsWithChords: (map['lyricsWithChords'] as String?) ?? '',
        isFavorite: (map['isFavorite'] as bool?) ?? false,
        imagePath: imagePath,
      ));
      count++;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$count songs are imported!')),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Import failed!')),
    );
  }
}