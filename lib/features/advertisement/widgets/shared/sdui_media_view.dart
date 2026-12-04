import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/widgets/cached_img.dart';
import 'package:pscommunitymobileapp/features/advertisement/widgets/sdui_ad_scaffold.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Atomic SDUI Video Player widget.
/// - Uses `youtube_player_iframe` for YouTube links (`youtu.be/...`, `youtube.com/...`).
/// - Uses `video_player` for direct media streams (`.mp4`, `.m3u8`, etc.).
/// - Auto-pauses both video & audio whenever < 85% visible on screen, when
///   navigating to another route, switching tabs, or backgrounding the app.
class SduiVideoView extends StatefulWidget {
  final String url;
  final String? thumbnailUrl;
  final double aspectRatio;
  final double borderRadius;
  final String fit;
  final String align;
  final String valign;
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
    this.fit = 'cover',
    this.align = 'center',
    this.valign = 'middle',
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

class _SduiVideoViewState extends State<SduiVideoView>
    with RouteAware, WidgetsBindingObserver {
  VideoPlayerController? _controller;
  YoutubePlayerController? _ytController;
  String? _youtubeId;
  bool _initialized = false;
  bool _isMuted = true;
  bool _hasError = false;
  bool _isRouteActive = true;
  bool _isTickerEnabled = true;
  bool _isAppResumed = true;
  bool _isVisibleEnough = true;
  bool _isScopeVisible = true;
  ModalRoute<dynamic>? _subscribedRoute;
  ScrollPosition? _scrollPosition;
  Duration _remaining = Duration.zero;

  bool get _canPlayNow =>
      widget.autoPlay &&
      _isRouteActive &&
      _isTickerEnabled &&
      _isAppResumed &&
      _isVisibleEnough &&
      _isScopeVisible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isMuted = widget.mutedByDefault;
    _youtubeId = _extractYouTubeId(widget.url);
    if (_youtubeId != null) {
      _initYouTubePlayer(_youtubeId!);
    } else {
      _initVideo();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && route != _subscribedRoute) {
      AppRouter.routeObserver.unsubscribe(this);
      _subscribedRoute = route;
      AppRouter.routeObserver.subscribe(this, route);
    }
    _isRouteActive = route?.isCurrent ?? true;

    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (_isTickerEnabled != tickerEnabled) {
      _isTickerEnabled = tickerEnabled;
      if (!tickerEnabled) {
        _syncPlaybackState();
      }
    }

    final scopeVisible = SduiAdVisibilityScope.of(context);
    if (_isScopeVisible != scopeVisible) {
      _isScopeVisible = scopeVisible;
      _syncPlaybackState();
    }

    final newScrollPos = Scrollable.maybeOf(context)?.position;
    if (newScrollPos != _scrollPosition) {
      _scrollPosition?.removeListener(_onScrollChanged);
      _scrollPosition = newScrollPos;
      _scrollPosition?.addListener(_onScrollChanged);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  void _onScrollChanged() {
    _checkVisibility();
  }

  void _checkVisibility() {
    if (!mounted) return;
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        !renderObject.attached) {
      _setVisible(false);
      return;
    }

    final size = renderObject.size;
    if (size.height <= 0 || size.width <= 0) {
      _setVisible(false);
      return;
    }

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final screenSize = MediaQuery.sizeOf(context);

    final visibleTop = topLeft.dy.clamp(0.0, screenSize.height);
    final visibleBottom =
        (topLeft.dy + size.height).clamp(0.0, screenSize.height);
    final visibleLeft = topLeft.dx.clamp(0.0, screenSize.width);
    final visibleRight =
        (topLeft.dx + size.width).clamp(0.0, screenSize.width);

    final visibleH = (visibleBottom - visibleTop).clamp(0.0, size.height);
    final visibleW = (visibleRight - visibleLeft).clamp(0.0, size.width);
    final totalArea = size.height * size.width;
    final fraction = totalArea > 0 ? ((visibleH * visibleW) / totalArea) : 0.0;

    _setVisible(fraction >= 0.85);
  }

  void _setVisible(bool visible) {
    if (_isVisibleEnough == visible) {
      _syncPlaybackState();
      return;
    }
    _isVisibleEnough = visible;
    _syncPlaybackState();
  }

  @override
  void didPushNext() {
    _isRouteActive = false;
    _syncPlaybackState();
  }

  @override
  void didPopNext() {
    _isRouteActive = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _isAppResumed = false;
      _syncPlaybackState();
    } else if (state == AppLifecycleState.resumed) {
      _isAppResumed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
    }
  }

  void _syncPlaybackState() {
    if (_canPlayNow) {
      _resumePlayback();
    } else {
      _pausePlayback();
    }
  }

  void _pausePlayback() {
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized && ctrl.value.isPlaying) {
      ctrl.pause();
    }
    _ytController?.pauseVideo();
  }

  void _resumePlayback() {
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized && !ctrl.value.isPlaying) {
      ctrl.play();
    }
    _ytController?.playVideo();
  }

  static String? _extractYouTubeId(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final fromPkg = YoutubePlayerController.convertUrlToId(trimmed);
    if (fromPkg != null && fromPkg.isNotEmpty) return fromPkg;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }
    if (host.contains('youtube.com') &&
        uri.pathSegments.length >= 2 &&
        (uri.pathSegments[0] == 'shorts' || uri.pathSegments[0] == 'embed')) {
      return uri.pathSegments[1];
    }
    return null;
  }

  void _initYouTubePlayer(String videoId) {
    final ctrl = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: _canPlayNow,
      params: const YoutubePlayerParams(
        showControls: false,
        showFullscreenButton: false,
        showVideoAnnotations: false,
        enableCaption: false,
        strictRelatedVideos: true,
        playsInline: true,
        loop: true,
      ),
    );
    if (_isMuted) {
      ctrl.mute();
    }
    _ytController = ctrl;
  }

  String _resolveMediaUrl(String raw) {
    var resolved = raw.trim();
    if (resolved.isNotEmpty &&
        !resolved.startsWith('http://') &&
        !resolved.startsWith('https://')) {
      try {
        final baseUrl = AppEnvironment.I.apiBaseUrl;
        final cleanBase = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl;
        final cleanPath = resolved.startsWith('/') ? resolved : '/$resolved';
        resolved = '$cleanBase$cleanPath';
      } catch (_) {}
    }
    return resolved;
  }

  Future<void> _initVideo() async {
    final resolvedUrl = _resolveMediaUrl(widget.url);
    final uri = Uri.tryParse(resolvedUrl);
    if (uri == null || resolvedUrl.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
    );
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(widget.loop);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      controller.addListener(_onVideoTick);
      if (mounted) {
        setState(() {
          _initialized = true;
          _remaining = controller.value.duration - controller.value.position;
        });
        _checkVisibility();
      }
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _onVideoTick() {
    final ctrl = _controller;
    if (ctrl == null || !mounted || !ctrl.value.isInitialized) return;
    if (ctrl.value.hasError) {
      setState(() => _hasError = true);
      return;
    }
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

  BoxFit _parseBoxFit() {
    switch (widget.fit.toLowerCase().trim()) {
      case 'contain':
        return BoxFit.contain;
      case 'fill':
        return BoxFit.fill;
      default:
        return BoxFit.cover;
    }
  }

  Alignment _parseAlignment() {
    double x = 0.0;
    double y = 0.0;
    switch (widget.align.toLowerCase().trim()) {
      case 'left':
        x = -1.0;
        break;
      case 'right':
        x = 1.0;
        break;
    }
    switch (widget.valign.toLowerCase().trim()) {
      case 'top':
        y = -1.0;
        break;
      case 'bottom':
        y = 1.0;
        break;
    }
    return Alignment(x, y);
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScrollChanged);
    WidgetsBinding.instance.removeObserver(this);
    AppRouter.routeObserver.unsubscribe(this);
    _controller?.removeListener(_onVideoTick);
    _controller?.dispose();
    _ytController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = widget.aspectRatio > 0 ? widget.aspectRatio : 1.0;
    final boxFit = _parseBoxFit();
    final alignment = _parseAlignment();

    if (_youtubeId != null && _ytController != null) {
      return AspectRatio(
        aspectRatio: ratio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius.r),
          child: SizedBox.expand(
            child: IgnorePointer(
              child: YoutubePlayer(
                controller: _ytController!,
                aspectRatio: ratio,
              ),
            ),
          ),
        ),
      );
    }

    Widget content;
    if (_hasError) {
      content = (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty)
          ? CachedImg(
              url: widget.thumbnailUrl!,
              fit: boxFit,
              width: double.infinity,
            )
          : Container(
              color: Colors.black87,
              alignment: Alignment.center,
              child: Icon(
                Icons.play_circle_outline_rounded,
                color: Colors.white70,
                size: 36.sp,
              ),
            );
    } else {
      final videoSize = _controller?.value.size;
      final hasValidSize =
          videoSize != null && videoSize.width > 0 && videoSize.height > 0;

      content = Stack(
        fit: StackFit.expand,
        children: [
          if (widget.thumbnailUrl != null &&
              widget.thumbnailUrl!.isNotEmpty &&
              !_initialized)
            CachedImg(
              url: widget.thumbnailUrl!,
              fit: boxFit,
              width: double.infinity,
            ),
          if (_initialized && _controller != null && hasValidSize)
            RepaintBoundary(
              child: FittedBox(
                fit: boxFit,
                alignment: alignment,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: videoSize.width,
                  height: videoSize.height,
                  child: VideoPlayer(_controller!),
                ),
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
    }

    return AspectRatio(
      aspectRatio: ratio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius.r),
        child: content,
      ),
    );
  }
}
