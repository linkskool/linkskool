import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:linkschool/config/env_config.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_ad_manager.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_video_model.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class StudyTopicVideoScreen extends StatefulWidget {
  final StudyTopicVideo video;

  const StudyTopicVideoScreen({
    super.key,
    required this.video,
  });

  @override
  State<StudyTopicVideoScreen> createState() => _StudyTopicVideoScreenState();
}

class _StudyTopicVideoScreenState extends State<StudyTopicVideoScreen>
    with WidgetsBindingObserver {
  YoutubePlayerController? _youtubeController;
  VideoPlayerController? _videoController;
  BannerAd? _bannerAd;
  bool _isLoading = true;
  bool _isYouTube = false;
  bool _bannerAdLoaded = false;
  String? _error;
  int _bannerAdUnitIndex = 0;
  bool _allowRoutePop = false;
  bool _isNavigatingAway = false;
  bool _isHandlingBackNavigation = false;
  bool _didRestorePortrait = false;
  bool _isDirectFullscreenOpen = false;
  bool _shouldShowAdOnResume = false;

  List<String> get _bannerAdUnitIds {
    const unset = '__SET_VIA_DART_DEFINE__';
    return [
      EnvConfig.homeBannerAdKey,
      EnvConfig.discussionBannerAdKey,
      EnvConfig.gamifyBannerAdKey,
      EnvConfig.googleBannerAdsApiKey,
    ].where((id) => id.isNotEmpty && id != unset).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBannerAd();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializePlayer();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _youtubeController?.dispose();
    _videoController?.dispose();
    _bannerAd?.dispose();
    _restorePortraitMode();
    super.dispose();
  }

  void _loadBannerAd() {
    final ids = _bannerAdUnitIds;
    if (ids.isEmpty) return;

    _bannerAd?.dispose();
    _bannerAd = BannerAd(
      adUnitId: ids[_bannerAdUnitIndex],
      size: AdSize.mediumRectangle,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) return;
          setState(() {
            _bannerAd = ad as BannerAd;
            _bannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;

          final ids = _bannerAdUnitIds;
          if (_bannerAdUnitIndex < ids.length - 1) {
            setState(() {
              _bannerAdUnitIndex++;
              _bannerAdLoaded = false;
              _bannerAd = null;
            });
            _loadBannerAd();
            return;
          }

          setState(() {
            _bannerAd = null;
            _bannerAdLoaded = false;
          });
        },
      ),
    )..load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? false;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _pausePlayback();
      if (!_isNavigatingAway && isCurrentRoute) {
        _shouldShowAdOnResume = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_shouldShowAdOnResume) {
        _shouldShowAdOnResume = false;
        if (!isCurrentRoute) return;
        StudyAdManager.instance.showAppOpenIfEligible(context: context);
      }
    }
  }

  void _pausePlayback() {
    _youtubeController?.pause();
    _videoController?.pause();
  }

  Widget _buildBannerAd() {
    final ad = _bannerAd;
    if (!_bannerAdLoaded || ad == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      alignment: Alignment.center,
      child: SizedBox.fromSize(
        size: Size(
          ad.size.width.toDouble(),
          ad.size.height.toDouble(),
        ),
        child: AdWidget(ad: ad),
      ),
    );
  }

  Future<void> _enterFullscreenMode() async {
    _didRestorePortrait = false;
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  Future<void> _restorePortraitMode() async {
    if (_didRestorePortrait) return;
    _didRestorePortrait = true;
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  Future<void> _initializePlayer() async {
    final url = widget.video.url.trim();
    if (url.isEmpty) {
      setState(() {
        _error = 'Video is not available.';
        _isLoading = false;
      });
      return;
    }

    try {
      if (_isYouTubeUrl(url)) {
        final videoId = _extractYouTubeId(url);
        if (videoId == null) {
          throw Exception('Invalid YouTube link');
        }

        _youtubeController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(
            autoPlay: true,
            mute: false,
            enableCaption: true,
          ),
        );

        if (!mounted) return;
        setState(() {
          _isYouTube = true;
          _isLoading = false;
        });
        return;
      }

      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await _videoController!.initialize();
      await _videoController!.play();

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load video.';
        _isLoading = false;
      });
    }
  }

  bool _isYouTubeUrl(String url) {
    final normalized = url.toLowerCase();
    return normalized.contains('youtube.com') ||
        normalized.contains('youtu.be');
  }

  String? _extractYouTubeId(String url) {
    final regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    );
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  Widget _buildPlayer() {
    if (_isYouTube && _youtubeController != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: YoutubePlayerBuilder(
          onEnterFullScreen: _enterFullscreenMode,
          onExitFullScreen: _restorePortraitMode,
          player: YoutubePlayer(
            controller: _youtubeController!,
            showVideoProgressIndicator: true,
            progressColors: const ProgressBarColors(
              playedColor: Color(0xFF005EEA),
              handleColor: Color(0xFF005EEA),
            ),
            onReady: () {},
          ),
          builder: (context, player) => player,
        ),
      );
    }

    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    if (_isDirectFullscreenOpen) {
      return const SizedBox.shrink();
    }

    return AspectRatio(
      aspectRatio: controller.value.aspectRatio,
      child: Stack(
        alignment: Alignment.center,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                if (controller.value.isPlaying) {
                  controller.pause();
                } else {
                  controller.play();
                }
              });
            },
            child: VideoPlayer(controller),
          ),
          AnimatedOpacity(
            opacity: controller.value.isPlaying ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 180),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                iconSize: 48,
                color: Colors.white,
                onPressed: () {
                  setState(() {
                    if (controller.value.isPlaying) {
                      controller.pause();
                    } else {
                      controller.play();
                    }
                  });
                },
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: _openDirectFullscreen,
                icon: const Icon(Icons.fullscreen, color: Colors.white),
                tooltip: 'Fullscreen',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails() {
    final provider = widget.video.provider.trim();
    final duration = widget.video.duration.trim();

    if (provider.isEmpty && duration.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4ECF7)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (provider.isNotEmpty)
            _InfoChip(
              icon: Icons.smart_display_rounded,
              label: provider,
            ),
          if (duration.isNotEmpty)
            _InfoChip(
              icon: Icons.schedule_rounded,
              label: duration,
            ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    final displayTitle = widget.video.title.isNotEmpty
        ? widget.video.title
        : (widget.video.topicName ?? '');

    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black),
        onPressed: _handleBackNavigation,
      ),
      title: Text(
        displayTitle,
        style: AppTextStyles.normal600(
          fontSize: 18,
          color: AppColors.primaryLight,
        ),
      ),
    );
  }

  Future<void> _handleBackNavigation() async {
    if (_isHandlingBackNavigation || _isNavigatingAway) return;
    if (StudyAdManager.instance.isPresentingFullscreenAd) {
      return;
    }

    _isHandlingBackNavigation = true;
    _isNavigatingAway = true;
    _pausePlayback();
    await _restorePortraitMode();
    if (!mounted) return;
    setState(() {
      _allowRoutePop = true;
    });

    try {
      Navigator.of(context).pop();
    } finally {
      _isHandlingBackNavigation = false;
    }
  }

  Future<void> _openDirectFullscreen() async {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;

    _isDirectFullscreenOpen = true;
    if (mounted) {
      setState(() {});
    }

    await _enterFullscreenMode();
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullscreenVideoScreen(
          controller: controller,
          onExit: _restorePortraitMode,
        ),
      ),
    );

    if (mounted) {
      _isDirectFullscreenOpen = false;
      setState(() {});
      await _restorePortraitMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = widget.video.title.isNotEmpty
        ? widget.video.title
        : (widget.video.topicName ?? '');

    final scaffold = Scaffold(
      appBar: _buildAppBar(),
      body: Container(
        decoration: Constants.customStudyBoxDecoration(context),
        child: SafeArea(
          child: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.normal600(
                        fontSize: 15,
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                )
              : _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _buildPlayer(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: Text(
                            displayTitle,
                            style: AppTextStyles.normal700(
                              fontSize: 20,
                              color: AppColors.textLight,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _buildDetails(),
                        ),
                        const SizedBox(height: 12),
                        _buildBannerAd(),
                        const SizedBox(height: 16),
                      ],
                    ),
        ),
      ),
    );

    return PopScope(
      canPop: _allowRoutePop,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _allowRoutePop) return;
        await _handleBackNavigation();
      },
      child: scaffold,
    );
  }
}

class _FullscreenVideoScreen extends StatelessWidget {
  final VideoPlayerController controller;
  final Future<void> Function() onExit;

  const _FullscreenVideoScreen({
    required this.controller,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await onExit();
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () async {
                      await onExit();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.eLearningBtnColor1),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTextStyles.normal600(
              fontSize: 13,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }
}
