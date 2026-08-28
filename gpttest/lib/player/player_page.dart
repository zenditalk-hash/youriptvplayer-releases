import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import 'native_vlc_engine.dart';
import 'package:vlc_player/vlc_player.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.item, required this.settings});
  final MediaItem item;
  final PlaybackSettings settings;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final NativeVlcEngine _engine = NativeVlcEngine(settings: widget.settings);
  var _controlsVisible = true;
  var _volume = 100.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _engine.play(widget.item));
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  Future<void> _toggleFullscreen() async {
    await windowManager.setFullScreen(!(await windowManager.isFullScreen()));
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.space): _engine.togglePause,
          const SingleActivator(LogicalKeyboardKey.keyF): _toggleFullscreen,
          const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _engine.seek(
                _engine.controller.value.position > const Duration(seconds: 10)
                    ? _engine.controller.value.position - const Duration(seconds: 10)
                    : Duration.zero,
              ),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => _engine.seek(
                _engine.controller.value.position + const Duration(seconds: 10),
              ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: GestureDetector(
              onTap: () => setState(() => _controlsVisible = !_controlsVisible),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  VlcPlayer(
                    controller: _engine.controller,
                    backgroundColor: Colors.black,
                    fit: VlcVideoFit.contain,
                  ),
                  AnimatedOpacity(
                    opacity: _controlsVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: IgnorePointer(
                      ignoring: !_controlsVisible,
                      child: _PlayerControls(
                        item: widget.item,
                        engine: _engine,
                        volume: _volume,
                        onVolumeChanged: (value) {
                          setState(() => _volume = value);
                          _engine.setVolume(value.round());
                        },
                        onClose: () => Navigator.of(context).maybePop(),
                        onFullscreen: _toggleFullscreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _PlayerControls extends StatelessWidget {
  const _PlayerControls({
    required this.item,
    required this.engine,
    required this.volume,
    required this.onVolumeChanged,
    required this.onClose,
    required this.onFullscreen,
  });
  final MediaItem item;
  final NativeVlcEngine engine;
  final double volume;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onClose;
  final VoidCallback onFullscreen;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: AnimatedBuilder(
          animation: engine,
          builder: (context, _) {
            final value = engine.controller.value;
            final duration = value.duration;
            final max = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
            return DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xB3000000), Colors.transparent, Color(0xD9000000)],
                ),
              ),
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(children: <Widget>[
                      IconButton(onPressed: onClose, icon: const Icon(Icons.arrow_back)),
                      const SizedBox(width: 12),
                      Expanded(child: Text(item.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                      Text(engine.status.name, style: const TextStyle(color: AppTheme.textMuted)),
                    ]),
                  ),
                  const Spacer(),
                  if (engine.status == EngineStatus.retrying)
                    Text('Reconnecting… ${engine.retryAttempt}', style: const TextStyle(color: Colors.white)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Slider(
                      value: value.position.inMilliseconds.clamp(0, max.toInt()).toDouble(),
                      max: max,
                      onChanged: duration == Duration.zero
                          ? null
                          : (next) => engine.seek(Duration(milliseconds: next.round())),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
                    child: Row(children: <Widget>[
                      IconButton(onPressed: () => engine.seek(value.position > const Duration(seconds: 10) ? value.position - const Duration(seconds: 10) : Duration.zero), icon: const Icon(Icons.replay_10)),
                      IconButton(
                        iconSize: 42,
                        onPressed: engine.togglePause,
                        icon: Icon(engine.status == EngineStatus.playing ? Icons.pause_circle : Icons.play_circle),
                      ),
                      IconButton(onPressed: () => engine.seek(value.position + const Duration(seconds: 10)), icon: const Icon(Icons.forward_10)),
                      const Spacer(),
                      const Icon(Icons.volume_up),
                      SizedBox(width: 120, child: Slider(value: volume, max: 200, onChanged: onVolumeChanged)),
                      IconButton(onPressed: onFullscreen, icon: const Icon(Icons.fullscreen)),
                    ]),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
