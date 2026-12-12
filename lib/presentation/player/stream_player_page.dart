import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/video_detail.dart';
import '../../data/sources/r34_api.dart';
import '../../providers/settings_providers.dart';

class StreamPlayerPage extends ConsumerStatefulWidget {
  const StreamPlayerPage({
    super.key,
    required this.title,
    required this.sources,
  });

  final String title;
  final List<VideoSource> sources;

  @override
  ConsumerState<StreamPlayerPage> createState() => _StreamPlayerPageState();
}

class _StreamPlayerPageState extends ConsumerState<StreamPlayerPage> {
  static const List<double> _speeds = [0.5, 0.75, 1, 1.25, 1.5, 2];

  /// Dragging across the full player width jumps this many seconds.
  static const int _dragSeekRangeSeconds = 90;

  VideoPlayerController? _controller;
  VideoSource? _current;
  String? _error;
  bool _loading = true;
  Duration _resumeAt = Duration.zero;
  double _speed = 1;
  bool _autoPlay = true;
  bool _dragSeekEnabled = true;
  bool _preferHighestQuality = true;

  bool _dragging = false;
  double _dragStartX = 0;
  Duration _dragStartPosition = Duration.zero;
  Duration _previewPosition = Duration.zero;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    final settings = ref.read(appSettingsProvider);
    _speed = settings.defaultSpeed;
    _autoPlay = settings.autoPlay;
    _dragSeekEnabled = settings.dragSeekEnabled;
    _preferHighestQuality = settings.preferHighestQuality;
    _open(_initialSource());
  }

  VideoSource? _initialSource() {
    if (widget.sources.isEmpty) return null;
    return _preferHighestQuality ? widget.sources.last : widget.sources.first;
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
      await controller.setPlaybackSpeed(_speed);
      if (_resumeAt > Duration.zero) {
        await controller.seekTo(_resumeAt);
      }
      if (_autoPlay) {
        await controller.play();
      }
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

  Future<void> _switchSpeed(double speed) async {
    final controller = _controller;
    if (speed == _speed && controller != null) return;
    setState(() => _speed = speed);
    await controller?.setPlaybackSpeed(speed);
  }

  void _onDragStart(DragStartDetails details) {
    if (!_dragSeekEnabled) return;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    _dragStartX = details.localPosition.dx;
    _dragStartPosition = controller.value.position;
    _previewPosition = _dragStartPosition;
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final ratio = (details.localPosition.dx - _dragStartX) / width;
    final offset = Duration(
      seconds: (ratio * _dragSeekRangeSeconds).round(),
    );
    final total = _controller?.value.duration ?? Duration.zero;
    var target = _dragStartPosition + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    setState(() => _previewPosition = target);
  }

  void _onDragEnd() {
    if (!_dragging) return;
    final target = _previewPosition;
    setState(() => _dragging = false);
    _controller?.seekTo(target);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final controls =
        controller != null && _error == null ? _controls(controller) : null;

    if (!isLandscape) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [_rotateButton()],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _videoArea(controller)),
              if (controls != null) controls,
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _videoArea(controller),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    color: Colors.white,
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  _rotateButton(),
                ],
              ),
            ),
          ),
          if (controls != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: SafeArea(top: false, child: controls),
              ),
            ),
        ],
      ),
    );
  }

  Widget _rotateButton() {
    return IconButton(
      tooltip: '旋转屏幕',
      onPressed: _toggleOrientation,
      icon: const Icon(Icons.screen_rotation),
      color: Colors.white,
    );
  }

  Future<void> _toggleOrientation() async {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    await SystemChrome.setPreferredOrientations(
      isLandscape
          ? const [DeviceOrientation.portraitUp]
          : const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
  }

  Widget _videoArea(VideoPlayerController? controller) {
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: _dragSeekEnabled ? _onDragStart : null,
        onHorizontalDragUpdate: _dragSeekEnabled
            ? (details) => _onDragUpdate(details, constraints.maxWidth)
            : null,
        onHorizontalDragEnd: _dragSeekEnabled ? (_) => _onDragEnd() : null,
        onHorizontalDragCancel: _dragSeekEnabled ? _onDragEnd : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (controller != null)
              Center(
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio <= 0
                      ? 16 / 9
                      : controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
            if (_loading) const CircularProgressIndicator(),
            if (_dragging) _seekPreview(controller),
            if (_error != null) _errorBox(),
          ],
        ),
      ),
    );
  }

  Widget _seekPreview(VideoPlayerController? controller) {
    final total = controller?.value.duration ?? Duration.zero;
    final delta = _previewPosition - _dragStartPosition;
    final sign = delta.isNegative ? '-' : '+';
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.72),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${_format(_previewPosition)} / ${_format(total)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$sign${delta.inSeconds.abs()}s',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBox() {
    return Padding(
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
                  (widget.sources.isEmpty ? null : widget.sources.last),
            ),
            child: const Text('重试'),
          ),
        ],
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
                  _speedButton(),
                  if (widget.sources.length > 1) _qualityButton(),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _speedButton() {
    final label = _speed == _speed.roundToDouble()
        ? '${_speed.toInt()}x'
        : '${_speed}x';
    return PopupMenuButton<double>(
      onSelected: _switchSpeed,
      itemBuilder: (context) => [
        for (final speed in _speeds)
          PopupMenuItem<double>(
            value: speed,
            child: Text(speed == _speed ? '$speed（当前）' : '$speed'),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  Widget _qualityButton() {
    return PopupMenuButton<VideoSource>(
      onSelected: _switchQuality,
      itemBuilder: (context) => [
        for (final source in widget.sources)
          PopupMenuItem<VideoSource>(
            value: source,
            child: Text(source.label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
