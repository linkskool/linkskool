import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/explore/cbt/back_navigation_interstitial_helper.dart';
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

class _StudyTopicVideoScreenState extends State<StudyTopicVideoScreen> {
  YoutubePlayerController? _youtubeController;
  VideoPlayerController? _videoController;
  bool _isLoading = true;
  bool _isYouTube = false;
  String? _error;
  bool _allowRoutePop = false;
  bool _isNavigatingAway = false;
  bool _isHandlingBackNavigation = false;
  bool _hasShownEntryInterstitial = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showEntryInterstitial();
    });
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _showEntryInterstitial() async {
    if (_hasShownEntryInterstitial || _isNavigatingAway || !mounted) {
      return;
    }

    _hasShownEntryInterstitial = true;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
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
        child: YoutubePlayer(
          controller: _youtubeController!,
          showVideoProgressIndicator: true,
          progressColors: const ProgressBarColors(
            playedColor: Color(0xFF005EEA),
            handleColor: Color(0xFF005EEA),
          ),
        ),
      );
    }

    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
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
    if (mounted) {
      setState(() {
        _allowRoutePop = true;
      });
    }

    try {
      await popThenShowInterstitial(
        popNavigation: () => Navigator.of(context).pop(),
        showInterstitial: (targetContext) =>
            StudyAdManager.instance.showInterstitialIfEligible(
          context: targetContext,
        ),
      );
    } finally {
      _isHandlingBackNavigation = false;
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
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _buildPlayer(),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          displayTitle,
                          style: AppTextStyles.normal700(
                            fontSize: 20,
                            color: AppColors.textLight,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildDetails(),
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
