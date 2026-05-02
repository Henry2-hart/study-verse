import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../services/focus_audio_controller.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusTrack {
  final String name;
  final String asset;

  const _FocusTrack(this.name, this.asset);
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  static const List<_FocusTrack> _builtInTracks = [
    _FocusTrack('Focus music', 'assets/audio/Focus music.mp3'),
  ];

  static const List<int> _sessionOptions = [15, 25, 45, 60, 90, 120];

  final FocusAudioController _audio = FocusAudioController.instance;
  Timer? _timer;

  late Duration _sessionLength;
  late Duration _remaining;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    final defaultMinutes = ref.read(settingsProvider).defaultFocusMinutes;
    _sessionLength = Duration(minutes: defaultMinutes);
    _remaining = _sessionLength;
    _audio.addListener(_handleAudioChanged);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audio.removeListener(_handleAudioChanged);
    super.dispose();
  }

  void _handleAudioChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void _startTimer() {
    if (_isRunning) return;

    if (_remaining == Duration.zero) {
      _remaining = _sessionLength;
    }

    setState(() {
      _isRunning = true;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining.inSeconds <= 1) {
        _timer?.cancel();
        setState(() {
          _remaining = Duration.zero;
          _isRunning = false;
        });
        _showSnack('Focus session complete');
        return;
      }

      setState(() {
        _remaining -= const Duration(seconds: 1);
      });
    });
  }

  void _pauseTimer() {
    if (!_isRunning) return;
    _timer?.cancel();
    setState(() {
      _isRunning = false;
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _remaining = _sessionLength;
      _isRunning = false;
    });
  }

  Future<void> _setSessionLength(
    int minutes, {
    bool persistPreference = true,
  }) async {
    final normalized = minutes.clamp(5, 240).toInt();
    _timer?.cancel();

    setState(() {
      _sessionLength = Duration(minutes: normalized);
      _remaining = _sessionLength;
      _isRunning = false;
    });

    if (persistPreference) {
      await ref
          .read(settingsProvider.notifier)
          .setDefaultFocusMinutes(normalized);
    }
  }

  Future<void> _pickCustomDuration() async {
    final controller = TextEditingController(
      text: _sessionLength.inMinutes.toString(),
    );

    final minutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Custom Study Time'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.black),
          decoration: const InputDecoration(hintText: 'Enter minutes'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 5) {
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (minutes == null) {
      return;
    }

    await _setSessionLength(minutes);
  }

  Future<void> _pickAndPlayDeviceTrack() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.audio);

      if (result == null || result.files.single.path == null) return;

      final file = result.files.single;
      await _audio.playFile(filePath: file.path!, label: file.name);
    } catch (_) {
      _showSnack('Failed to load audio');
    }
  }

  Future<void> _playBuiltInTrack(int index) async {
    final track = _builtInTracks[index];
    try {
      await _audio.playAsset(assetPath: track.asset, label: track.name);
    } catch (_) {
      _showSnack('Failed to play ${track.name}');
    }
  }

  Future<void> _toggleMusic() async {
    if (!_audio.hasSelectedTrack) {
      _showSnack('Select a track first');
      return;
    }

    await _audio.togglePlayback();
  }

  Future<void> _stopMusic() async {
    await _audio.stop();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final topContentInset = AppTheme.contentTopInset(context, extra: 8);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Focus Mode'), centerTitle: true),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, topContentInset, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Focus Timer',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                ),
                const SizedBox(height: 12),
                Text(
                  'Choose how long you want to study before you start.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final minutes in _sessionOptions)
                      ChoiceChip(
                        label: Text(
                          '$minutes min',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                        ),
                        selected: _sessionLength.inMinutes == minutes,
                        selectedColor: const Color(0xFFFF8F00),
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.20),
                          ),
                        ),
                        onSelected: (_) => _setSessionLength(minutes),
                      ),
                    OutlinedButton.icon(
                      onPressed: _pickCustomDuration,
                      icon: const Icon(Icons.tune),
                      label: const Text('Custom'),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.all(42),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.1),
                      border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _formatDuration(_remaining),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 34, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_sessionLength.inMinutes} minute session',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _isRunning ? _pauseTimer : _startTimer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8F00),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_isRunning ? 'Pause' : 'Start Focus'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _resetTimer,
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Play Focus Music',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickAndPlayDeviceTrack,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.library_music,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Choose from device',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'In-app tracks',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                                fontWeight: FontWeight.w600,
                              ),
                      ),
                      const SizedBox(height: 10),
                      for (int i = 0; i < _builtInTracks.length; i++)
                        _TrackTile(
                          track: _builtInTracks[i],
                          selected:
                              _audio.currentTrackLabel ==
                              _builtInTracks[i].name,
                          onTap: () => _playBuiltInTrack(i),
                        ),
                      const SizedBox(height: 14),
                      if (_audio.currentTrackLabel != null)
                        Text(
                          'Now selected: ${_audio.currentTrackLabel}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _toggleMusic,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF8F00),
                                foregroundColor: Colors.white,
                              ),
                              icon: Icon(
                                _audio.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                              label: Text(_audio.isPlaying ? 'Pause' : 'Play'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _audio.hasSelectedTrack
                                  ? _stopMusic
                                  : null,
                              icon: const Icon(Icons.stop),
                              label: const Text('Stop'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  final _FocusTrack track;
  final bool selected;
  final VoidCallback onTap;

  const _TrackTile({
    required this.track,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
      ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.18)
      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08);
    final borderColor = selected
      ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35)
      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.15);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(
                Icons.graphic_eq,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  track.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                ),
              ),
              Icon(
                Icons.play_arrow,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
