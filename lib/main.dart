import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

void main() => runApp(const RetroPlayerApp());

class RetroPlayerApp extends StatelessWidget {
  const RetroPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Retro Player',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF14171F),
      ),
      home: const WinampHome(),
    );
  }
}

class WinampHome extends StatefulWidget {
  const WinampHome({super.key});

  @override
  State<WinampHome> createState() => _WinampHomeState();
}

class _WinampHomeState extends State<WinampHome> {
  final AudioPlayer _player = AudioPlayer();
  final OnAudioQuery _audioQuery = OnAudioQuery();

  List<SongModel> _songs = [];
  int _currentIndex = -1;
  bool _hasPermission = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _initAudio();
    _player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.durationStream.listen((d) {
      if (mounted && d != null) setState(() => _duration = d);
    });
  }

  Future<void> _initAudio() async {
    final granted = await _audioQuery.permissionsRequest();
    if (!mounted) return;
    setState(() => _hasPermission = granted);
    if (granted) {
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );
      if (mounted) setState(() => _songs = songs);
    }
  }

  Future<void> _playAt(int index) async {
    if (index < 0 || index >= _songs.length) return;
    final song = _songs[index];
    final uri = song.uri;
    if (uri == null) return;
    setState(() => _currentIndex = index);
    await _player.setAudioSource(AudioSource.uri(Uri.parse(uri)));
    await _player.play();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final currentTitle = (_currentIndex >= 0 && _currentIndex < _songs.length)
        ? _songs[_currentIndex].title
        : 'PARCA SECILMEDI';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F2633),
        title: const Text('WINAMP // RETRO PLAYER', style: TextStyle(fontSize: 15)),
        actions: [
          IconButton(onPressed: _initAudio, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0B0E12),
              border: Border.all(color: const Color(0xFF39FF14), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF39FF14),
                    fontWeight: TextOverflow.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(_position), style: const TextStyle(color: Color(0xFF39FF14))),
                    Text(_fmt(_duration), style: const TextStyle(color: Color(0xFF39FF14))),
                  ],
                ),
                Slider(
                  value: _duration.inMilliseconds > 0
                      ? _position.inMilliseconds.clamp(0, _duration.inMilliseconds).toDouble()
                      : 0,
                  max: _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1,
                  activeColor: const Color(0xFF39FF14),
                  inactiveColor: const Color(0xFF263226),
                  onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous),
                      onPressed: () => _playAt(_currentIndex - 1),
                    ),
                    StreamBuilder<PlayerState>(
                      stream: _player.playerStateStream,
                      builder: (context, snap) {
                        final playing = snap.data?.playing ?? false;
                        return IconButton(
                          iconSize: 36,
                          icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
                          color: const Color(0xFF39FF14),
                          onPressed: () async {
                            if (playing) {
                              await _player.pause();
                            } else if (_currentIndex >= 0) {
                              await _player.play();
                            } else if (_songs.isNotEmpty) {
                              await _playAt(0);
                            }
                          },
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next),
                      onPressed: () => _playAt(_currentIndex + 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: !_hasPermission
                ? Center(
                    child: ElevatedButton(
                      onPressed: _initAudio,
                      child: const Text('Ses Izni Ver'),
                    ),
                  )
                : _songs.isEmpty
                    ? const Center(child: Text('Cihazda ses dosyasi bulunamadi'))
                    : ListView.builder(
                        itemCount: _songs.length,
                        itemBuilder: (context, i) {
                          final s = _songs[i];
                          final active = i == _currentIndex;
                          return ListTile(
                            dense: true,
                            selected: active,
                            selectedTileColor: const Color(0xFF1F2B22),
                            title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text(s.artist ?? 'Bilinmeyen', maxLines: 1),
                            onTap: () => _playAt(i),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

