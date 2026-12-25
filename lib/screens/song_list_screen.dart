import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/song.dart';
import '../utils/backup.dart';
import 'add_edit_screen.dart';
import 'view_song_screen.dart';
import '../utils/metronome.dart';
import '../widgets/metronome_bar.dart';

enum SortMode { titleAZ, artistAZ, recentFirst }

class SongListScreen extends StatefulWidget {
  const SongListScreen({super.key});

  @override
  State<SongListScreen> createState() => _SongListScreenState();
}

class _SongListScreenState extends State<SongListScreen> {
  final Box<Song> box = Hive.box<Song>('songs');
  final Metronome _screenMetronome = Metronome();
  final TextEditingController _searchController = TextEditingController();
  String query = '';
  SortMode sortMode = SortMode.titleAZ;
  bool showFavoritesOnly = false;

  // Track expanded state of artist collage cards
  final Set<String> _expandedArtists = {};
  final Set<String> _collapsedWhenSearching = {};

  List<Song> _filteredAndSorted(Box<Song> currentBox) {
    final q = query.toLowerCase();

    var songs = currentBox.values.where((s) {
      final matchesQuery = s.title.toLowerCase().contains(q) ||
          s.artist.toLowerCase().contains(q);
      final matchesFavorite = !showFavoritesOnly || s.isFavorite;
      return matchesQuery && matchesFavorite;
    }).toList();

    switch (sortMode) {
      case SortMode.titleAZ:
        songs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SortMode.artistAZ:
        songs.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        break;
      case SortMode.recentFirst:
        songs = songs.reversed.toList();
        break;
    }

    return songs;
  }

  Map<String, List<Song>> _groupedByArtist(List<Song> songs) {
    final Map<String, List<Song>> map = {};
    for (final song in songs) {
      final artist = song.artist.trim().isEmpty ? 'Unknown Artist' : song.artist.trim();
      map.putIfAbsent(artist, () => []).add(song);
    }
    for (final artist in map.keys) {
      map[artist]!.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return map;
  }

  List<String> _sortedArtistNames(Map<String, List<Song>> grouped) {
    final artists = grouped.keys.toList();
    artists.sort((a, b) {
      if (a == 'Unknown Artist') return 1;
      if (b == 'Unknown Artist') return -1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
    return artists;
  }

  bool _isArtistExpanded(String artist) {
    if (query.trim().isNotEmpty) {
      // Auto-expand on search results for immediate visibility
      return !_collapsedWhenSearching.contains(artist);
    }
    return _expandedArtists.contains(artist);
  }

  void _toggleArtist(String artist) {
    setState(() {
      if (query.trim().isNotEmpty) {
        if (_collapsedWhenSearching.contains(artist)) {
          _collapsedWhenSearching.remove(artist);
        } else {
          _collapsedWhenSearching.add(artist);
        }
      } else {
        if (_expandedArtists.contains(artist)) {
          _expandedArtists.remove(artist);
        } else {
          _expandedArtists.add(artist);
        }
      }
    });
  }

  Future<void> confirmDelete(Song song) async {
    if (song.isPreloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This is a default song — cannot delete')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete song?'),
        content: Text('"${song.title}" permanent deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await song.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 14, top: 8, bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset('assets/app_icon.png', fit: BoxFit.cover),
            ),
          ),
        ),
        title: ValueListenableBuilder(
          valueListenable: box.listenable(),
          builder: (context, Box<Song> b, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Sindu Chords',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              Text(
                '${b.length} ${b.length == 1 ? 'song' : 'songs'} in library',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.timer_outlined, color: primaryColor, size: 20),
            ),
            tooltip: 'Metronome & Rhythm Accompaniment',
            onPressed: _showRhythmBottomSheet,
          ),
          PopupMenuButton<SortMode>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.sort_rounded, color: primaryColor, size: 20),
            ),
            tooltip: 'Sort songs',
            onSelected: (mode) => setState(() => sortMode = mode),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: SortMode.titleAZ,
                child: Row(
                  children: [
                    Icon(Icons.sort_by_alpha, color: sortMode == SortMode.titleAZ ? primaryColor : Colors.grey),
                    const SizedBox(width: 10),
                    const Text('Title A-Z'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: SortMode.artistAZ,
                child: Row(
                  children: [
                    Icon(Icons.groups_rounded, color: sortMode == SortMode.artistAZ ? primaryColor : Colors.grey),
                    const SizedBox(width: 10),
                    const Text('Artist Collage'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: SortMode.recentFirst,
                child: Row(
                  children: [
                    Icon(Icons.history, color: sortMode == SortMode.recentFirst ? primaryColor : Colors.grey),
                    const SizedBox(width: 10),
                    const Text('Recently added'),
                  ],
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.04),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.more_vert_rounded, size: 20),
            ),
            onSelected: (value) {
              if (value == 'export') exportSongs(context, box);
              if (value == 'import') importSongs(context, box);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.upload_file, color: Colors.blue),
                    SizedBox(width: 10),
                    Text('Backup / Export'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.download_for_offline, color: Colors.green),
                    SizedBox(width: 10),
                    Text('Import Backup'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter header section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => query = value),
                decoration: InputDecoration(
                  hintText: sortMode == SortMode.artistAZ
                      ? 'Search artist (e.g. Athula Adikari)...'
                      : 'Search title or artist...',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: primaryColor),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => query = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
          ),

          // Chips bar (Filter Favorites & Quick Sort display)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                FilterChip(
                  selected: showFavoritesOnly,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        showFavoritesOnly ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 16,
                        color: showFavoritesOnly ? Colors.white : Colors.amber.shade700,
                      ),
                      const SizedBox(width: 6),
                      Text(showFavoritesOnly ? 'Favorites Only' : 'All Songs'),
                    ],
                  ),
                  selectedColor: primaryColor,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: showFavoritesOnly ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: showFavoritesOnly ? 2 : 0,
                  onSelected: (val) => setState(() => showFavoritesOnly = val),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  selected: sortMode == SortMode.titleAZ,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sort_by_alpha_rounded,
                        size: 15,
                        color: sortMode == SortMode.titleAZ ? primaryColor : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      const Text('A-Z Songs'),
                    ],
                  ),
                  selectedColor: primaryColor.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: sortMode == SortMode.titleAZ ? primaryColor : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (_) => setState(() => sortMode = SortMode.titleAZ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  selected: sortMode == SortMode.artistAZ,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.groups_rounded,
                        size: 15,
                        color: sortMode == SortMode.artistAZ ? primaryColor : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      const Text('Artist Collage'),
                    ],
                  ),
                  selectedColor: primaryColor.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: sortMode == SortMode.artistAZ ? primaryColor : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (_) => setState(() => sortMode = SortMode.artistAZ),
                ),
              ],
            ),
          ),

          // Songs List
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: box.listenable(),
              builder: (context, Box<Song> b, _) {
                final songs = _filteredAndSorted(b);

                if (songs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.music_off_rounded, size: 40, color: primaryColor.withOpacity(0.6)),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          query.isNotEmpty ? 'No songs match "$query"' : 'No songs found',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap + button to add your favorite chords',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  );
                }

                // If in Artist Collage mode, render grouped artist collages!
                if (sortMode == SortMode.artistAZ) {
                  final grouped = _groupedByArtist(songs);
                  final artistNames = _sortedArtistNames(grouped);

                  return ListView.builder(
                    padding: const EdgeInsets.only(top: 6, bottom: 84),
                    itemCount: artistNames.length,
                    itemBuilder: (context, index) {
                      final artist = artistNames[index];
                      final artistSongs = grouped[artist] ?? [];
                      final isExpanded = _isArtistExpanded(artist);

                      return _buildArtistCard(
                        context,
                        artist: artist,
                        artistSongs: artistSongs,
                        primaryColor: primaryColor,
                        isExpanded: isExpanded,
                        onToggleExpand: () => _toggleArtist(artist),
                      );
                    },
                  );
                }

                // Title A-Z or Recent Songs view
                final matchingArtistNames = query.trim().isNotEmpty
                    ? b.values
                        .map((s) => s.artist.trim())
                        .where((a) => a.isNotEmpty && a.toLowerCase().contains(query.trim().toLowerCase()))
                        .toSet()
                        .toList()
                    : <String>[];

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 6, bottom: 84),
                  itemCount: songs.length + (matchingArtistNames.isNotEmpty ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (matchingArtistNames.isNotEmpty && index == 0) {
                      final topArtist = matchingArtistNames.first;
                      final artistSongCount = b.values.where((s) => s.artist.trim() == topArtist).length;
                      return InkWell(
                        onTap: () => setState(() => sortMode = SortMode.artistAZ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: primaryColor.withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.groups_rounded, size: 20, color: primaryColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Artist matched: $topArtist ($artistSongCount ${artistSongCount == 1 ? 'song' : 'songs'})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                'View Collage →',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final songIndex = matchingArtistNames.isNotEmpty ? index - 1 : index;
                    final song = songs[songIndex];
                    final firstChar = song.title.isNotEmpty ? song.title[0].toUpperCase() : '🎵';

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black.withOpacity(0.04)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6C4CE0).withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                primaryColor.withOpacity(0.85),
                                const Color(0xFF9C27B0),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              firstChar,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          song.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Color(0xFF1E1638),
                            height: 1.25,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Row(
                            children: [
                              Icon(Icons.mic_none_rounded, size: 13, color: Colors.grey.shade500),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  song.artist.isEmpty ? 'Unknown Artist' : song.artist,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              icon: Icon(
                                song.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                                color: song.isFavorite ? Colors.amber.shade700 : Colors.grey.shade400,
                                size: 22,
                              ),
                              onPressed: () {
                                song.isFavorite = !song.isFavorite;
                                song.save();
                              },
                              tooltip: 'Favorite toggle',
                            ),
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                              icon: Icon(Icons.more_vert_rounded, color: Colors.grey.shade600, size: 19),
                              onSelected: (action) {
                                if (action == 'edit') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => AddEditScreen(song: song)),
                                  );
                                } else if (action == 'delete') {
                                  confirmDelete(song);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_rounded, size: 18, color: Colors.blue),
                                      SizedBox(width: 8),
                                      Text('Edit'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  enabled: !song.isPreloaded,
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: song.isPreloaded ? Colors.grey : Colors.red,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Delete',
                                        style: TextStyle(
                                          color: song.isPreloaded ? Colors.grey : Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ViewSongScreen(song: song)),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              primaryColor,
              const Color(0xFF7C4DFF),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          elevation: 0,
          backgroundColor: Colors.transparent,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'Add Song',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditScreen()),
          ),
        ),
      ),
    );
  }

  Widget _buildArtistCard(
    BuildContext context, {
    required String artist,
    required List<Song> artistSongs,
    required Color primaryColor,
    required bool isExpanded,
    required VoidCallback onToggleExpand,
  }) {
    final initial = artist.isNotEmpty ? artist[0].toUpperCase() : '🎤';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpanded ? primaryColor.withOpacity(0.3) : Colors.black.withOpacity(0.04),
          width: isExpanded ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isExpanded
                ? primaryColor.withOpacity(0.08)
                : const Color(0xFF6C4CE0).withOpacity(0.03),
            blurRadius: isExpanded ? 12 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Artist Header (Tap to expand/collapse)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggleExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor,
                          const Color(0xFF9C27B0),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          artist,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1638),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${artistSongs.length} ${artistSongs.length == 1 ? 'song' : 'songs'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.music_note_rounded, size: 14, color: primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          '${artistSongs.length}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey.shade600,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Songs List
          if (isExpanded) ...[
            const Divider(height: 1, thickness: 1, indent: 12, endIndent: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: artistSongs.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                thickness: 0.5,
                indent: 48,
                endIndent: 12,
                color: Colors.grey.shade100,
              ),
              itemBuilder: (context, idx) {
                final song = artistSongs[idx];
                return InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ViewSongScreen(song: song)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${idx + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            song.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: Color(0xFF1E1638),
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: Icon(
                            song.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: song.isFavorite ? Colors.amber.shade700 : Colors.grey.shade400,
                            size: 20,
                          ),
                          onPressed: () {
                            song.isFavorite = !song.isFavorite;
                            song.save();
                            setState(() {});
                          },
                          tooltip: 'Favorite toggle',
                        ),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          icon: Icon(Icons.more_vert_rounded, color: Colors.grey.shade600, size: 18),
                          onSelected: (action) {
                            if (action == 'edit') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AddEditScreen(song: song)),
                              );
                            } else if (action == 'delete') {
                              confirmDelete(song);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_rounded, size: 18, color: Colors.blue),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              enabled: !song.isPreloaded,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: song.isPreloaded ? Colors.grey : Colors.red,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Delete',
                                    style: TextStyle(
                                      color: song.isPreloaded ? Colors.grey : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }

  void _showRhythmBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF7F6FB),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.music_note, color: Color(0xFF6C4CE0)),
                    const SizedBox(width: 8),
                    const Text(
                      'Guitar Rhythm Accompaniment',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              MetronomeBar(metronome: _screenMetronome),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _screenMetronome.dispose();
    super.dispose();
  }
}