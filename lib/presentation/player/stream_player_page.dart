import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/video_detail.dart';
import '../../data/sources/r34_api.dart';

class StreamPlayerPage extends StatefulWidget {
  const StreamPlayerPage({
    super.key,
    required this.title,
    required this.sources,
  });

  final String title;
  final List<VideoSource> sources;

  @override
  State<StreamPlayerPage> createState() => _StreamPlayerPageState();
}

class _StreamPlayerPageState extends State<StreamPlayerPage> {
  VideoPlayerController? _controller;
  VideoSource? _current;
  String? _error;
  bool _loading = true;
  Duration _resumeAt = Duration.zero;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _open(widget.sources.isEmpty ? null : widget.sources.last);
  }

  @override
  void dispose() {
    _controller?.dispose();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  Future<void> _open(VideoSource? source) async {
    if (source == null) {
      setState(() {
        _loading = false;
        _error = '没有可播放的视频地址';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(source.url),
      httpHeaders: R34Api.mediaHeaders,
    );

    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      if (_resumeAt > Duration.zero) {
        await controller.seekTo(_resumeAt);
      }
      await controller.play();
      final previous = _controller;
      setState(() {
        _controller = controller;
        _current = source;
        _loading = false;
      });
      await previous?.dispose();
    } catch (error) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '播放失败：$error';
      });
    }
  }

  Future<void> _switchQuality(VideoSource source) async {
    if (_current?.url == source.url) return;
    _resumeAt = _controller?.value.position ?? Duration.zero;
    await _open(source);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (controller != null)
                      AspectRatio(
                        aspectRatio: controller.value.aspectRatio <= 0
                            ? 16 / 9
                            : controller.value.aspectRatio,
                        child: VideoPlayer(controller),
                      ),
                    if (_loading) const CircularProgressIndicator(),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => _open(
                                _current ??
                                    (widget.sources.isEmpty
                                        ? null
                                        : widget.sources.last),
                              ),
                              child: const Text('重试'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (controller != null && _error == null) _controls(controller),
          ],
        ),
      ),
    );
  }

  Widget _controls(VideoPlayerController controller) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final total = value.duration.inMilliseconds;
        final max = total <= 0 ? 1.0 : total.toDouble();
        final position =
            value.position.inMilliseconds.clamp(0, total).toDouble();
        final sliderValue = position.clamp(0.0, max).toDouble();

        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: sliderValue,
                max: max,
                activeColor: AppTheme.accent,
                onChanged: (value) =>
                    controller.seekTo(Duration(milliseconds: value.round())),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        value.isPlaying ? controller.pause() : controller.play(),
                    icon: Icon(
                      value.isPlaying ? Icons.pause : Icons.play_arrow,
                    ),
                  ),
                  Text(
                    '${_format(value.position)} / ${_format(value.duration)}',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  if (value.isBuffering)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  if (widget.sources.length > 1)
                    PopupMenuButton<VideoSource>(
                      onSelected: _switchQuality,
                      itemBuilder: (context) => [
                        for (final source in widget.sources)
                          PopupMenuItem<VideoSource>(
                            value: source,
                            child: Text(source.label),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.high_quality, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              _current?.label ?? '清晰度',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _format(Duration duration) {
    final seconds = duration.inSeconds % 60;
    final minutes = (duration.inSeconds ~/ 60) % 60;
    final hours = duration.inSeconds ~/ 3600;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$minutes:$ss';
  }
}