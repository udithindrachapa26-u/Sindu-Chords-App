import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:hive_flutter/hive_flutter.dart';
import 'models/song.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(SongAdapter());

  final songsBox = await Hive.openBox<Song>('songs');
  final metaBox = await Hive.openBox('app_meta');

  final alreadySeeded = metaBox.get('seeded_v1', defaultValue: false) as bool;

  if (!alreadySeeded) {
    try {
      final jsonStr = await rootBundle.loadString('assets/preloaded_songs.json');
      final data = jsonDecode(jsonStr) as List;

      for (final item in data) {
        final map = item as Map<String, dynamic>;
        songsBox.add(Song(
          title: (map['title'] as String?) ?? '',
          artist: (map['artist'] as String?) ?? '',
          lyricsWithChords: (map['lyricsWithChords'] as String?) ?? '',
          isPreloaded: true,
        ));
      }
    } catch (_) {
      // asset file eka nathnam, seed karanna baa — app eka empty ekakin start wenawa
    }
    await metaBox.put('seeded_v1', true);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sindu Chords',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C4CE0),
          primary: const Color(0xFF6C4CE0),
          secondary: const Color(0xFF7C4DFF),
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F6FB),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF1E1638),
          titleTextStyle: TextStyle(
            color: Color(0xFF1E1638),
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shadowColor: const Color(0xFF6C4CE0).withOpacity(0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: const Color(0xFF6C4CE0).withOpacity(0.06), width: 1),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: const Color(0xFF6C4CE0),
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.black.withOpacity(0.05)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF6C4CE0), width: 1.5),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}