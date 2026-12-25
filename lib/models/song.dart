import 'package:hive/hive.dart';

part 'song.g.dart';

@HiveType(typeId: 0)
class Song extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  String lyricsWithChords;

  @HiveField(2, defaultValue: '')
  String artist;

  @HiveField(3, defaultValue: false)
  bool isFavorite;

  @HiveField(4, defaultValue: false)
  bool isPreloaded;

  @HiveField(5, defaultValue: '')
  String imagePath;

  Song({
    required this.title,
    required this.lyricsWithChords,
    this.artist = '',
    this.isFavorite = false,
    this.isPreloaded = false,
    this.imagePath = '',
  });
}