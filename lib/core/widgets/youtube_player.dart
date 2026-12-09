import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

class YoutubeScreen extends StatefulWidget {
  final String youtubeVideoID;
  final double? width;
  final double? height;
  final double aspectRatio;
  final bool autoPlay;
  final bool loop;
  final bool muted;
  final bool showMuteToggle;
  final bool? shouldPlay;

  const YoutubeScreen({
    super.key,
    required this.youtubeVideoID,
    this.width,
    this.height,
    this.aspectRatio = 16 / 9,
    this.autoPlay = true,
    this.loop = false,
    this.muted = false,
    this.showMuteToggle = false,
    this.shouldPlay,
  });

  @override
  State<YoutubeScreen> createState() => _YoutubeScreenState();
}

class _YoutubeScreenState extends State<YoutubeScreen> {
  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _sub;
  late bool _isMuted;

  bool get _effectiveCanPlay => widget.shouldPlay ?? widget.autoPlay;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.muted;
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.youtubeVideoID,
      autoPlay: _effectiveCanPlay,
      params: YoutubePlayerParams(
        mute: _isMuted,
        loop: widget.loop,
        showControls: false,
        showFullscreenButton: false,
        enableKeyboard: false,
        enableCaption: false,
        showVideoAnnotations: false,
        strictRelatedVideos: true,
        playsInline: true,
      ),
    );
    _sub = _controller.listen((value) {
      if (!mounted) return;
      if (value.playerState == PlayerState.cued && _effectiveCanPlay) {
        _controller.playVideo();
      } else if (value.playerState == PlayerState.ended) {
        _controller.seekTo(seconds: 0, allowSeekAhead: true);
        if (widget.loop && _effectiveCanPlay) {
          _controller.playVideo();
        } else {
          _controller.pauseVideo();
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant YoutubeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.youtubeVideoID != widget.youtubeVideoID &&
        widget.youtubeVideoID.isNotEmpty) {
      _controller.cueVideoById(videoId: widget.youtubeVideoID);
    }
    if (oldWidget.shouldPlay != widget.shouldPlay && widget.shouldPlay != null) {
      if (widget.shouldPlay!) {
        _controller.playVideo();
      } else {
        _controller.pauseVideo();
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller.close();
    super.dispose();
  }

  Future<void> _toggleMute() async {
    final nextMuted = !_isMuted;
    if (nextMuted) {
      await _controller.mute();
    } else {
      await _controller.unMute();
    }
    if (mounted) setState(() => _isMuted = nextMuted);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? 225,
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: YoutubePlayer(
                controller: _controller,
                aspectRatio: widget.aspectRatio,
              ),
            ),
          ),
          if (widget.showMuteToggle)
            Positioned(
              right: 10,
              bottom: 10,
              child: GestureDetector(
                onTap: _toggleMute,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
