import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:video_player/video_player.dart';

/// Atomic SDUI Video Player widget with auto-play, muted-by-default,
/// countdown timer (`00:10`) and mute/unmute toggle overlay.
class SduiVideoView extends StatefulWidget {
  final String url;
  final String? thumbnailUrl;
  final double aspectRatio;
  final double borderRadius;
  final bool autoPlay;
  final bool loop;
  final bool mutedByDefault;
  final bool showMuteToggle;
  final bool showTimer;
  final int durationSeconds;

  const SduiVideoView({
    super.key,
    required this.url,
    this.thumbnailUrl,
    this.aspectRatio = 1.0,
    this.borderRadius = 12,
    this.autoPlay = true,
    this.loop = true,
    this.mutedByDefault = true,
    this.showMuteToggle = true,
    this.showTimer = true,
    this.durationSeconds = 0,
  });

  @override
  State<SduiVideoView> createState() => _SduiVideoViewState();
}

class _SduiVideoViewState extends State<SduiVideoView> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _isMuted = true;
  bool _hasError = false;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.mutedByDefault;
    _initVideo();
  }

  Future<void> _initVideo() async {
    final uri = Uri.tryParse(widget.url.trim());
    if (uri == null || widget.url.trim().isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(uri);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(widget.loop);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      controller.addListener(_onVideoTick);
      if (widget.autoPlay) {
        await controller.play();
      }
      if (mounted) {
        setState(() {
          _initialized = true;
          _remaining = controller.value.duration - controller.value.position;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _onVideoTick() {
    final ctrl = _controller;
    if (ctrl == null || !mounted || !ctrl.value.isInitialized) return;
    final rem = ctrl.value.duration - ctrl.value.position;
    if (rem.inSeconds != _remaining.inSeconds) {
      setState(() {
        _remaining = rem.isNegative ? Duration.zero : rem;
      });
    }
  }

  Future<void> _toggleMute() async {
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    final nextMuted = !_isMuted;
    await ctrl.setVolume(nextMuted ? 0.0 : 1.0);
    if (mounted) setState(() => _isMuted = nextMuted);
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 3599);
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _controller?.removeListener(_onVideoTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _hasError
        ? CachedImg(
            url: widget.thumbnailUrl ?? '',
            fit: BoxFit.cover,
            width: double.infinity,
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              if (widget.thumbnailUrl != null &&
                  widget.thumbnailUrl!.isNotEmpty &&
                  !_initialized)
                CachedImg(
                  url: widget.thumbnailUrl!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              if (_initialized && _controller != null)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _controller!.value.size.width,
                    height: _controller!.value.size.height,
                    child: VideoPlayer(_controller!),
                  ),
                )
              else
                const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              Positioned(
                right: 10.w,
                bottom: 10.h,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.showTimer)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          _initialized
                              ? _formatDuration(_remaining)
                              : _formatDuration(
                                  Duration(seconds: widget.durationSeconds),
                                ),
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (widget.showMuteToggle) ...[
                      SizedBox(width: 6.w),
                      GestureDetector(
                        onTap: _toggleMute,
                        child: Container(
                          padding: EdgeInsets.all(6.w),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isMuted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 16.sp,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );

    return AspectRatio(
      aspectRatio: widget.aspectRatio > 0 ? widget.aspectRatio : 1.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius.r),
        child: content,
      ),
    );
  }
}
