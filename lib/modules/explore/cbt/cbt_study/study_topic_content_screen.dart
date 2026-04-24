import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/ads/cbt_scoped_ad_manager.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/explore/cbt/back_navigation_interstitial_helper.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_ad_manager.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_topic_video_screen.dart';
import 'package:linkschool/modules/explore/cbt/cbt_plans_screen.dart';
import 'package:linkschool/modules/explore/cbt/widgets/cbt_continue_ads_dialog.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_content_models.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_video_model.dart';
import 'package:linkschool/modules/providers/explore/study_topic_learning_controller.dart';
import 'package:linkschool/modules/services/cbt_subscription_service.dart';

class StudyTopicContentScreen extends StatefulWidget {
  final Map<String, dynamic> response;
  final String topicTitle;
  final bool showEntryInterstitialOnOpen;

  const StudyTopicContentScreen({
    super.key,
    required this.response,
    required this.topicTitle,
    this.showEntryInterstitialOnOpen = true,
  });

  @override
  State<StudyTopicContentScreen> createState() =>
      _StudyTopicContentScreenState();
}

class _StudyTopicContentScreenState extends State<StudyTopicContentScreen>
    with WidgetsBindingObserver {
  late final StudyTopicLearningController _controller;
  final CbtSubscriptionService _subscriptionService = CbtSubscriptionService();
  PageController? _pageController;
  bool _allowRoutePop = false;
  bool _isNavigatingAway = false;
  bool _isHandlingBackNavigation = false;
  bool _hasShownEntryInterstitial = false;
  bool _shouldShowAdOnResume = false;
  int _lastRewardGateSectionCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = StudyTopicLearningController(response: widget.response);
    _controller.addListener(_handleControllerUpdate);
    _initialize();
    if (widget.showEntryInterstitialOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showEntryInterstitial();
      });
    }
  }

  Future<void> _initialize() async {
    await _controller.initialize();
    if (!mounted) return;

    _pageController = PageController(
      initialPage: _controller.currentSectionIndex,
    );
    setState(() {});
  }

  void _handleControllerUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_handleControllerUpdate);
    _controller.dispose();
    _pageController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? false;

    if (state == AppLifecycleState.paused) {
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

  Future<void> _goToPage(int index) async {
    if (_pageController == null) return;
    final pageCount = _controller.totalPages;
    if (pageCount <= 0) return;

    final target = index.clamp(0, pageCount - 1);
    await _pageController!.animateToPage(
      target,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
    await _controller.goToSection(target);
  }

  Future<void> _showEntryInterstitial() async {
    if (_hasShownEntryInterstitial || _isNavigatingAway || !mounted) {
      return;
    }

    _hasShownEntryInterstitial = true;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
  }

  Future<void> _handleNext() async {
    if (!_controller.initialized || _controller.loading) return;

    if (_controller.showingCompletionPage) {
      await _openFinalQuiz();
      return;
    }

    final section = _controller.currentSection;
    if (section != null && _controller.shouldTriggerQuizForCurrentSection()) {
      final result = await Navigator.push<StudyTopicQuizResult>(
        context,
        MaterialPageRoute(
          builder: (_) => StudyTopicQuizScreen(
            title: section.title.isNotEmpty ? section.title : widget.topicTitle,
            quizKey: _controller.quizKeyForSection(section),
            questions: section.quiz,
            isFinalQuiz: false,
          ),
        ),
      );

      if (result == null || !mounted) return;
      await _controller.markSectionQuizCompleted(
          section: section, result: result);

      await _showSectionCompletionInterstitial();
      if (!mounted) return;

      final shouldContinue = await _maybePromptRewardGate();
      if (!shouldContinue || !mounted) {
        return;
      }
    }

    final nextIndex = math.min(
      _controller.currentSectionIndex + 1,
      _controller.totalPages - 1,
    );
    await _goToPage(nextIndex);
  }

  Future<void> _handlePrevious() async {
    if (!_controller.initialized || _controller.loading) return;
    final previousIndex = math.max(_controller.currentSectionIndex - 1, 0);
    await _goToPage(previousIndex);
  }

  Future<void> _openLessonVideo() async {
    final video = _controller.bundle.lessonVideo;
    if (video == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyTopicVideoScreen(video: video),
      ),
    );
  }

  Future<void> _openFinalQuiz() async {
    final finalQuiz = _controller.bundle.finalQuiz;
    if (finalQuiz.isEmpty) {
      await _closeStudyPage();
      return;
    }

    final result = await Navigator.push<StudyTopicQuizResult>(
      context,
      MaterialPageRoute(
        builder: (_) => StudyTopicQuizScreen(
          title: 'Final Quiz',
          quizKey: _controller.finalQuizKey,
          questions: finalQuiz,
          isFinalQuiz: true,
        ),
      ),
    );

    if (result == null || !mounted) return;
    await _controller.markFinalQuizCompleted(result);
    if (!mounted) return;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
  }

  Future<void> _showSectionCompletionInterstitial() async {
    if (!mounted) return;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
  }

  Future<bool> _showStudyRewardedPaywall() {
    final currentContext = context;
    return StudyAdManager.instance.showRewardedForPaywall(
      context: currentContext,
    );
  }

  Future<bool> _confirmEndStudySession() async {
    if (!_controller.initialized ||
        _controller.loading ||
        _controller.showingCompletionPage) {
      return true;
    }

    if (!mounted) return false;

    final shouldEnd = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End study session?'),
        content: const Text(
          'Your progress will be saved. Do you want to continue studying or end this session now?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Continue'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('End'),
          ),
        ],
      ),
    );

    return shouldEnd ?? false;
  }

  Future<bool> _maybePromptRewardGate() async {
    final completedSections = _controller.completedSectionQuizzes.length;
    if (completedSections < 3 ||
        completedSections % 3 != 0 ||
        _lastRewardGateSectionCount == completedSections) {
      return true;
    }

    final tier = await StudyAdManager.instance.getTier(context);
    if (tier != CbtScopedAdTier.continueWithAds) {
      return true;
    }

    if (!mounted) return true;
    _lastRewardGateSectionCount = completedSections;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CbtContinueAdsDialog(
        title: 'Continue Lesson',
        message:
            'Choose how to keep going after this section. You can pay, watch ads, or close the lesson now.',
        submitLabel: 'Close Lesson',
        onWatchAds: () async {
          final rewarded = await StudyAdManager.instance.showRewardedForPaywall(
            context: context,
          );
          if (!rewarded) return false;

          await _subscriptionService.setAdMode('continue_with_ads');
          return true;
        },
        onSubscribe: () async {
          final planResult = await Navigator.of(context).push<Object?>(
            MaterialPageRoute(
              builder: (_) => CbtPlansScreen(
                showTrialButton: false,
                preferTrialLabel: false,
              ),
            ),
          );

          if (!mounted) return false;

          if (planResult == 'continue_ads') {
            await _subscriptionService.setAdMode('continue_with_ads');
            final rewarded = await _showStudyRewardedPaywall();
            return rewarded;
          }

          if (planResult == true) {
            return true;
          }

          return false;
        },
        onSubmitTest: () {
          Navigator.of(dialogContext).pop('close');
        },
      ),
    );

    if (result == 'close' || result == null || !mounted) {
      await _closeStudyPage();
      return false;
    }
    return result == 'ads' || result == 'subscribe';
  }

  Future<void> _closeStudyPage() async {
    if (!mounted) return;
    final shouldResetProgress =
        _controller.finalQuizCompleted || _controller.bundle.finalQuiz.isEmpty;
    if (shouldResetProgress) {
      await _controller.clearProgress();
    }
    if (!mounted) return;
    _isNavigatingAway = true;
    if (mounted) {
      setState(() {
        _allowRoutePop = true;
      });
    }
    await popThenShowInterstitial(
      popNavigation: () => Navigator.of(context).pop(),
      showInterstitial: (targetContext) =>
          StudyAdManager.instance.showInterstitialIfEligible(
        context: targetContext,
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
    final shouldEndStudy = await _confirmEndStudySession();
    if (!shouldEndStudy || !mounted) {
      _isHandlingBackNavigation = false;
      _isNavigatingAway = false;
      return;
    }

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

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black),
        onPressed: _handleBackNavigation,
      ),
      title: Text(
        widget.topicTitle,
        style: AppTextStyles.normal600(
          fontSize: 18,
          color: AppColors.primaryLight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget scaffold;

    if (_controller.error != null) {
      scaffold = Scaffold(
        appBar: _buildAppBar(),
        body: Container(
          decoration: Constants.customStudyBoxDecoration(context),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    'Could not load study content',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal700(
                      fontSize: 18,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _controller.error!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal500(
                      fontSize: 13,
                      color: AppColors.text7Light,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } else if (!_controller.initialized ||
        _controller.loading ||
        _pageController == null) {
      scaffold = Scaffold(
        appBar: _buildAppBar(),
        body: Container(
          decoration: Constants.customStudyBoxDecoration(context),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    } else {
      final bundle = _controller.bundle;
      final sectionCount = bundle.sections.length;
      final currentIndex = _controller.currentSectionIndex;
      final isCompletionPage = _controller.showingCompletionPage;
      final hasLessonVideo = bundle.lessonVideo != null;
      final progress = sectionCount == 0
          ? 1.0
          : (currentIndex.clamp(0, sectionCount)) / sectionCount;

      scaffold = Scaffold(
        appBar: _buildAppBar(),
        body: Container(
          decoration: Constants.customStudyBoxDecoration(context),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = DateTime.now().millisecondsSinceEpoch / 1000.0;
                      final pulseA =
                          1 + (math.sin(t * 2 * math.pi * 0.12) * 0.05);
                      final pulseB =
                          1 + (math.cos(t * 2 * math.pi * 0.1) * 0.06);
                      return Stack(
                        children: [
                          Positioned(
                            top: -50,
                            right: -30,
                            child: Transform.scale(
                              scale: pulseA,
                              child: Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4EA5FF)
                                      .withValues(alpha: 0.11),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -70,
                            left: -45,
                            child: Transform.scale(
                              scale: pulseB,
                              child: Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2AC6A3)
                                      .withValues(alpha: 0.09),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: progress.clamp(0.0, 1.0),
                            backgroundColor: const Color(0xFFE6EEF9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF005EEA),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isCompletionPage
                              ? 'Completion'
                              : 'Section ${currentIndex + 1} of ${sectionCount == 0 ? 1 : sectionCount}',
                          style: AppTextStyles.normal600(
                            fontSize: 13,
                            color: AppColors.text7Light,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (index) {
                        _controller.goToSection(index);
                      },
                      itemCount: _controller.totalPages,
                      itemBuilder: (context, index) {
                        if (index >= sectionCount) {
                          final finalQuizScore = _controller
                              .scoreForQuiz(_controller.finalQuizKey);
                          return _StudyCompletionPage(
                            topicTitle: bundle.topicName.isNotEmpty
                                ? bundle.topicName
                                : widget.topicTitle,
                            finalQuizCompleted: _controller.finalQuizCompleted,
                            finalQuizScore: finalQuizScore,
                            finalQuizTotal: bundle.finalQuiz.length,
                            performanceLabel: finalQuizScore != null
                                ? _controller.performanceLabelForScore(
                                    finalQuizScore,
                                    bundle.finalQuiz.length,
                                  )
                                : '',
                            onTakeFinalQuiz: _openFinalQuiz,
                            onClose: _closeStudyPage,
                          );
                        }

                        final section = bundle.sections[index];
                        return _StudyTopicSectionPage(
                          section: section,
                          sectionNumber: index + 1,
                          totalSections: sectionCount,
                          categoryName: bundle.categoryName,
                          lessonVideo: bundle.lessonVideo,
                          onVideoTap: hasLessonVideo ? _openLessonVideo : null,
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                currentIndex > 0 ? _handlePrevious : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.eLearningBtnColor1,
                              side: const BorderSide(
                                color: Color(0xFFB9CCEB),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Previous'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _handleNext,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.eLearningBtnColor1,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              isCompletionPage
                                  ? (bundle.finalQuiz.isEmpty
                                      ? 'Finish'
                                      : _controller.finalQuizCompleted
                                          ? 'Review Final Quiz'
                                          : 'Take Final Quiz')
                                  : _controller
                                          .shouldTriggerQuizForCurrentSection()
                                      ? 'Take Quiz'
                                      : 'Next',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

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

class _Badge extends StatelessWidget {
  final String label;
  final IconData icon;

  const _Badge({
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFD4E5FF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.eLearningBtnColor1),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.normal600(
              fontSize: 11,
              color: AppColors.eLearningBtnColor1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyTopicSectionPage extends StatefulWidget {
  final StudyTopicSection section;
  final int sectionNumber;
  final int totalSections;
  final String categoryName;
  final StudyTopicVideo? lessonVideo;
  final VoidCallback? onVideoTap;

  const _StudyTopicSectionPage({
    required this.section,
    required this.sectionNumber,
    required this.totalSections,
    required this.categoryName,
    required this.lessonVideo,
    required this.onVideoTap,
  });

  @override
  State<_StudyTopicSectionPage> createState() => _StudyTopicSectionPageState();
}

class _StudyTopicSectionPageState extends State<_StudyTopicSectionPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      key: PageStorageKey(widget.section.sectionKey),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: [
        _StudySectionTitle(
          section: widget.section,
          sectionNumber: widget.sectionNumber,
          totalSections: widget.totalSections,
          categoryName: widget.categoryName,
          lessonVideo: widget.lessonVideo,
          onVideoTap: widget.onVideoTap,
        ),
        const SizedBox(height: 12),
        ...widget.section.cards.asMap().entries.map((entry) {
          return _SectionEntrance(
            index: entry.key,
            child: _renderCard(entry.value),
          );
        }),
        if (widget.section.media.isNotEmpty) const SizedBox(height: 12),
        ...widget.section.media.asMap().entries.map((entry) {
          return _SectionEntrance(
            index: widget.section.cards.length + entry.key,
            child: _MediaAssetCard(asset: entry.value),
          );
        }),
      ],
    );
  }

  Widget _renderCard(StudyTopicCardBlock card) {
    switch (card.type) {
      case 'highlight':
        return _HighlightCard(card: card);
      case 'list':
        return _ListCard(card: card);
      case 'pairs':
        return _PairsCard(card: card);
      case 'worked_example':
      case 'worked-example':
        return _WorkedExampleCard(card: card);
      case 'text':
      default:
        return _TextCard(card: card);
    }
  }
}

class _StudySectionTitle extends StatelessWidget {
  final StudyTopicSection section;
  final int sectionNumber;
  final int totalSections;
  final String categoryName;
  final StudyTopicVideo? lessonVideo;
  final VoidCallback? onVideoTap;

  const _StudySectionTitle({
    required this.section,
    required this.sectionNumber,
    required this.totalSections,
    required this.categoryName,
    required this.lessonVideo,
    required this.onVideoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Section $sectionNumber of $totalSections',
                style: AppTextStyles.normal600(
                  fontSize: 12,
                  color: AppColors.eLearningBtnColor1,
                ),
              ),
              const Spacer(),
              if (categoryName.isNotEmpty)
                _Badge(label: categoryName, icon: Icons.local_offer_rounded),
            ],
          ),
          const SizedBox(height: 6),
          if (section.title.isNotEmpty)
            Text(
              section.title,
              style: AppTextStyles.normal700(
                fontSize: 18,
                color: AppColors.textLight,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Swipe horizontally to move between sections, or use the buttons below.',
            style: AppTextStyles.normal500(
              fontSize: 13,
              color: AppColors.text7Light,
            ),
          ),
          if (lessonVideo != null && onVideoTap != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onVideoTap,
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('Open lesson video'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.eLearningBtnColor1,
                  side: const BorderSide(color: Color(0xFFB9CCEB)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _SectionEntrance({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index * 80)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 14),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: child,
      ),
    );
  }
}

class _TextCard extends StatelessWidget {
  final StudyTopicCardBlock card;

  const _TextCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: const Color(0xFF005EEA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(title: card.title, icon: Icons.subject_rounded),
          if (card.hasBody) ...[
            const SizedBox(height: 12),
            Text(
              card.body,
              style: AppTextStyles.normal500(
                fontSize: 15,
                color: AppColors.textLight,
                // ignore: deprecated_member_use
              ).copyWith(height: 1.6),
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  final StudyTopicCardBlock card;

  const _HighlightCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: const Color(0xFF8D5CFF),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF3ECFF),
          Color(0xFFFFFFFF),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(title: card.title, icon: Icons.bolt_rounded),
          if (card.hasBody) ...[
            const SizedBox(height: 12),
            Text(
              card.body,
              style: AppTextStyles.normal600(
                fontSize: 15,
                color: AppColors.textLight,
              ).copyWith(height: 1.6),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final StudyTopicCardBlock card;

  const _ListCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: const Color(0xFF0F9D7A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
              title: card.title, icon: Icons.format_list_bulleted_rounded),
          const SizedBox(height: 12),
          ...card.items.asMap().entries.map((entry) {
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 260 + (entry.key * 60)),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, (1 - value) * 10),
                    child: child,
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BulletLine(text: entry.value),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _PairsCard extends StatelessWidget {
  final StudyTopicCardBlock card;

  const _PairsCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: const Color(0xFFFF8B2F),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(title: card.title, icon: Icons.compare_arrows_rounded),
          const SizedBox(height: 12),
          ...card.pairs.map((pair) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE6EEF9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pair.term,
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pair.description,
                      style: AppTextStyles.normal500(
                        fontSize: 13,
                        color: AppColors.text7Light,
                      ).copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _WorkedExampleCard extends StatelessWidget {
  final StudyTopicCardBlock card;

  const _WorkedExampleCard({required this.card});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: const Color(0xFF2A69FF),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF4F8FF),
          Color(0xFFFFFFFF),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(title: card.title, icon: Icons.handyman_rounded),
          if (card.hasBody) ...[
            const SizedBox(height: 12),
            Text(
              card.body,
              style: AppTextStyles.normal500(
                fontSize: 15,
                color: AppColors.textLight,
              ).copyWith(height: 1.6),
            ),
          ],
          if (card.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...card.items.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2A69FF),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${entry.key + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: AppTextStyles.normal500(
                          fontSize: 14,
                          color: AppColors.textLight,
                        ).copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _MediaAssetCard extends StatelessWidget {
  final StudyTopicMediaAsset asset;

  const _MediaAssetCard({required this.asset});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: asset.isVideo ? const Color(0xFF005EEA) : const Color(0xFF16A085),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            title: asset.title.isNotEmpty ? asset.title : 'Media',
            icon:
                asset.isVideo ? Icons.play_circle_rounded : Icons.image_rounded,
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _openAsset(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: asset.isVideo
                        ? CachedNetworkImage(
                            imageUrl: asset.thumbnailUrl ?? '',
                            fit: BoxFit.cover,
                            placeholder: (context, _) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, _, __) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Color(0xFF005EEA),
                                  size: 48,
                                ),
                              ),
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: asset.url,
                            fit: BoxFit.cover,
                            placeholder: (context, _) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, _, __) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: Icon(
                                  Icons.broken_image_rounded,
                                  color: Colors.grey,
                                  size: 42,
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (asset.isVideo)
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (asset.provider != null || asset.duration != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if ((asset.provider ?? '').isNotEmpty)
                  _MediaChip(
                      label: asset.provider!,
                      icon: Icons.smart_display_rounded),
                if ((asset.duration ?? '').isNotEmpty)
                  _MediaChip(
                      label: asset.duration!, icon: Icons.schedule_rounded),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openAsset(BuildContext context) async {
    if (asset.isVideo) {
      final video = StudyTopicVideo(
        title: asset.title.isNotEmpty ? asset.title : 'Study video',
        url: asset.url,
        provider: asset.provider ?? '',
        duration: asset.duration ?? '',
        thumbnailUrl: asset.thumbnailUrl,
      );
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudyTopicVideoScreen(video: video),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _StudyImageViewerScreen(url: asset.url, title: asset.title),
      ),
    );
  }
}

class _MediaChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _MediaChip({
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.eLearningBtnColor1),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.normal600(
              fontSize: 12,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;

  const _BulletLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 9,
          height: 9,
          margin: const EdgeInsets.only(top: 7),
          decoration: const BoxDecoration(
            color: Color(0xFF005EEA),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.normal500(
              fontSize: 14,
              color: AppColors.textLight,
            ).copyWith(height: 1.6),
          ),
        ),
      ],
    );
  }
}

class _CardTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const _CardTitle({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F8FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.eLearningBtnColor1, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.normal700(
              fontSize: 16,
              color: AppColors.textLight,
            ),
          ),
        ),
      ],
    );
  }
}

class _BaseCard extends StatelessWidget {
  final Widget child;
  final Color accent;
  final Gradient? gradient;

  const _BaseCard({
    required this.child,
    required this.accent,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? Colors.white : null,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StudyCompletionPage extends StatelessWidget {
  final String topicTitle;
  final bool finalQuizCompleted;
  final int? finalQuizScore;
  final int finalQuizTotal;
  final String performanceLabel;
  final VoidCallback onTakeFinalQuiz;
  final VoidCallback onClose;

  const _StudyCompletionPage({
    required this.topicTitle,
    required this.finalQuizCompleted,
    required this.finalQuizScore,
    required this.finalQuizTotal,
    required this.performanceLabel,
    required this.onTakeFinalQuiz,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0E6BFF),
                    Color(0xFF44B1FF),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0E6BFF).withValues(alpha: 0.24),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.9, end: 1.0),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Colors.white,
                        size: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Congratulations! You’ve completed this topic',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal700(
                      fontSize: 22,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    topicTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal500(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    finalQuizCompleted
                        ? 'Final quiz completed'
                        : 'Ready for the final quiz',
                    style: AppTextStyles.normal700(
                      fontSize: 16,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    finalQuizCompleted && finalQuizScore != null
                        ? '$finalQuizScore / $finalQuizTotal correct • $performanceLabel'
                        : 'Take the final quiz to confirm mastery of the topic.',
                    style: AppTextStyles.normal500(
                      fontSize: 13,
                      color: AppColors.text7Light,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (finalQuizCompleted || finalQuizTotal == 0)
                    ? onClose
                    : onTakeFinalQuiz,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.eLearningBtnColor1,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  (finalQuizCompleted || finalQuizTotal == 0)
                      ? 'Close Topic'
                      : 'Take Final Quiz',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudyImageViewerScreen extends StatelessWidget {
  final String url;
  final String title;

  const _StudyImageViewerScreen({
    required this.url,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title.isNotEmpty ? title : 'Preview'),
      ),
      body: Center(
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (context, _) => const CircularProgressIndicator(),
            errorWidget: (context, _, __) => const Icon(
              Icons.broken_image_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }
}

class StudyTopicQuizScreen extends StatefulWidget {
  final String title;
  final String quizKey;
  final List<StudyTopicQuizQuestion> questions;
  final bool isFinalQuiz;

  const StudyTopicQuizScreen({
    super.key,
    required this.title,
    required this.quizKey,
    required this.questions,
    required this.isFinalQuiz,
  });

  @override
  State<StudyTopicQuizScreen> createState() => _StudyTopicQuizScreenState();
}

class _StudyTopicQuizScreenState extends State<StudyTopicQuizScreen> {
  int _currentIndex = 0;
  final Map<int, int> _answers = <int, int>{};
  bool _showSummary = false;
  bool _presentingResultSheet = false;

  StudyTopicQuizQuestion get _currentQuestion =>
      widget.questions[_currentIndex];

  int get _correctCount {
    var correct = 0;
    for (final entry in _answers.entries) {
      final question = widget.questions[entry.key];
      if (entry.value == question.correctAnswerIndex) {
        correct++;
      }
    }
    return correct;
  }

  void _selectAnswer(int answerIndex) {
    setState(() {
      _answers[_currentIndex] = answerIndex;
    });
  }

  Future<void> _handleNext() async {
    if (!_answers.containsKey(_currentIndex)) return;

    if (_currentIndex < widget.questions.length - 1) {
      setState(() {
        _currentIndex += 1;
      });
      return;
    }

    if (!widget.isFinalQuiz) {
      await _presentSectionQuizResultSheet();
      return;
    }

    setState(() {
      _showSummary = true;
    });
  }

  Future<void> _presentSectionQuizResultSheet() async {
    if (_presentingResultSheet) return;
    _presentingResultSheet = true;

    final result = StudyTopicQuizResult(
      quizKey: widget.quizKey,
      isFinalQuiz: false,
      correctCount: _correctCount,
      totalQuestions: widget.questions.length,
      answers: Map<int, int>.from(_answers),
    );

    final sheetResult = await showModalBottomSheet<StudyTopicQuizResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Material(
            color: Colors.transparent,
            child: _QuizSummarySheet(
              title: 'Quiz Complete',
              correctCount: result.correctCount,
              totalQuestions: result.totalQuestions,
              performanceLabel: _performanceLabel(),
              buttonLabel: 'Close',
              onClose: () => Navigator.of(sheetContext).pop(result),
            ),
          ),
        );
      },
    );

    _presentingResultSheet = false;
    if (!mounted || sheetResult == null) return;
    Navigator.of(context).pop(sheetResult);
  }

  void _finishQuiz() {
    Navigator.of(context).pop(
      StudyTopicQuizResult(
        quizKey: widget.quizKey,
        isFinalQuiz: widget.isFinalQuiz,
        correctCount: _correctCount,
        totalQuestions: widget.questions.length,
        answers: Map<int, int>.from(_answers),
      ),
    );
  }

  String _performanceLabel() {
    final total = widget.questions.length;
    if (total == 0) return 'No questions';
    final ratio = _correctCount / total;
    if (ratio >= 0.85) return 'Excellent';
    if (ratio >= 0.65) return 'Good';
    if (ratio >= 0.45) return 'Keep going';
    return 'Needs improvement';
  }

  @override
  Widget build(BuildContext context) {
    final isLastQuestion = _currentIndex == widget.questions.length - 1;

    return Scaffold(
      appBar: Constants.customAppBar(
        context: context,
        showBackButton: true,
        title: widget.title,
        showBackgroundIllustration: false,
      ),
      body: Container(
        decoration: Constants.customStudyBoxDecoration(context),
        child: SafeArea(
          top: false,
          child: widget.isFinalQuiz && _showSummary
              ? _QuizSummaryView(
                  title: widget.isFinalQuiz
                      ? 'Final Quiz Complete'
                      : 'Quiz Complete',
                  correctCount: _correctCount,
                  totalQuestions: widget.questions.length,
                  performanceLabel: _performanceLabel(),
                  buttonLabel: 'Continue',
                  onContinue: _finishQuiz,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              value: widget.questions.isEmpty
                                  ? 0
                                  : (_currentIndex + 1) /
                                      widget.questions.length,
                              backgroundColor: const Color(0xFFE6EEF9),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF005EEA),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Question ${_currentIndex + 1} of ${widget.questions.length}',
                            style: AppTextStyles.normal600(
                              fontSize: 13,
                              color: AppColors.text7Light,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        transitionBuilder: (child, animation) {
                          final offset = Tween<Offset>(
                            begin: const Offset(0.08, 0),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child:
                                SlideTransition(position: offset, child: child),
                          );
                        },
                        child: ListView(
                          key: ValueKey(_currentIndex),
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          children: [
                            _QuestionCard(
                              question: _currentQuestion,
                              selectedAnswer: _answers[_currentIndex],
                              questionIndex: _currentIndex,
                              totalQuestions: widget.questions.length,
                              onSelect: _selectAnswer,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _currentIndex > 0
                                  ? () {
                                      setState(() {
                                        _currentIndex -= 1;
                                      });
                                    }
                                  : null,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.eLearningBtnColor1,
                                side: const BorderSide(
                                  color: Color(0xFFB9CCEB),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text('Previous'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _answers.containsKey(_currentIndex)
                                  ? _handleNext
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.eLearningBtnColor1,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(isLastQuestion ? 'Finish' : 'Next'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final StudyTopicQuizQuestion question;
  final int? selectedAnswer;
  final int questionIndex;
  final int totalQuestions;
  final ValueChanged<int> onSelect;

  const _QuestionCard({
    required this.question,
    required this.selectedAnswer,
    required this.questionIndex,
    required this.totalQuestions,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isAnswered = selectedAnswer != null;
    final isCorrect = selectedAnswer == question.correctAnswerIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BaseCard(
          accent: const Color(0xFF005EEA),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _BloomChip(level: question.bloomLevel),
                  const Spacer(),
                  Text(
                    'Question ${questionIndex + 1} of $totalQuestions',
                    style: AppTextStyles.normal600(
                      fontSize: 12,
                      color: AppColors.text7Light,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                question.questionText,
                style: AppTextStyles.normal700(
                  fontSize: 18,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _BaseCard(
          accent: const Color(0xFF0F9D7A),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose one answer',
                style: AppTextStyles.normal700(
                  fontSize: 15,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: 12),
              ...question.options.asMap().entries.map((entry) {
                final optionIndex = entry.key;
                final option = entry.value;
                final isSelected = selectedAnswer == optionIndex;
                final showCorrect =
                    isAnswered && optionIndex == question.correctAnswerIndex;
                final showWrong = isAnswered &&
                    isSelected &&
                    optionIndex != question.correctAnswerIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _OptionCard(
                    text: option.text,
                    selected: isSelected,
                    correct: showCorrect,
                    wrong: showWrong,
                    onTap: () => onSelect(optionIndex),
                  ),
                );
              }),
            ],
          ),
        ),
        if (isAnswered) ...[
          const SizedBox(height: 12),
          _ExplanationCard(
            isCorrect: isCorrect,
            explanation: question.explanation,
          ),
        ],
      ],
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  final bool isCorrect;
  final String explanation;

  const _ExplanationCard({
    required this.isCorrect,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: isCorrect ? const Color(0xFF4CAF50) : const Color(0xFFE57373),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color:
                  isCorrect ? const Color(0xFFEAF8F0) : const Color(0xFFFFEEF0),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isCorrect ? Icons.check_circle_rounded : Icons.info_rounded,
              color:
                  isCorrect ? const Color(0xFF1A7F3B) : const Color(0xFFC62828),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrect ? 'Correct answer' : 'Review the explanation',
                  style: AppTextStyles.normal700(
                    fontSize: 15,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  explanation,
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: AppColors.text7Light,
                  ).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String text;
  final bool selected;
  final bool correct;
  final bool wrong;
  final VoidCallback onTap;

  const _OptionCard({
    required this.text,
    required this.selected,
    required this.correct,
    required this.wrong,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color borderColor = const Color(0xFFE4ECF7);
    Color backgroundColor = const Color(0xFFFDFEFF);
    IconData? icon;
    Color iconColor = AppColors.eLearningBtnColor1;

    if (correct) {
      borderColor = const Color(0xFF4CAF50);
      backgroundColor = const Color(0xFFEAF8F0);
      icon = Icons.check_circle_rounded;
      iconColor = const Color(0xFF4CAF50);
    } else if (wrong) {
      borderColor = const Color(0xFFE57373);
      backgroundColor = const Color(0xFFFFEEF0);
      icon = Icons.cancel_rounded;
      iconColor = const Color(0xFFE53935);
    } else if (selected) {
      borderColor = const Color(0xFF005EEA);
      backgroundColor = const Color(0xFFF3F8FF);
      icon = Icons.radio_button_checked_rounded;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(width: 10),
            ] else
              Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF005EEA)
                        : const Color(0xFFB9CCEB),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.normal600(
                  fontSize: 14,
                  color: AppColors.textLight,
                ).copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BloomChip extends StatelessWidget {
  final String level;

  const _BloomChip({required this.level});

  @override
  Widget build(BuildContext context) {
    final label = level.isNotEmpty ? level : 'quiz';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.normal700(
          fontSize: 11,
          color: AppColors.eLearningBtnColor1,
        ),
      ),
    );
  }
}

class _QuizSummaryView extends StatelessWidget {
  final String title;
  final int correctCount;
  final int totalQuestions;
  final String performanceLabel;
  final String buttonLabel;
  final VoidCallback onContinue;

  const _QuizSummaryView({
    required this.title,
    required this.correctCount,
    required this.totalQuestions,
    required this.performanceLabel,
    required this.buttonLabel,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = totalQuestions == 0
        ? 0
        : ((correctCount / totalQuestions) * 100).round();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0E6BFF),
                    Color(0xFF44B1FF),
                  ],
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 56,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal700(
                      fontSize: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$correctCount / $totalQuestions correct',
                    style: AppTextStyles.normal600(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$percentage% • $performanceLabel',
                    style: AppTextStyles.normal700(
                      fontSize: 30,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.eLearningBtnColor1,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizSummarySheet extends StatelessWidget {
  final String title;
  final int correctCount;
  final int totalQuestions;
  final String performanceLabel;
  final String buttonLabel;
  final VoidCallback onClose;

  const _QuizSummarySheet({
    required this.title,
    required this.correctCount,
    required this.totalQuestions,
    required this.performanceLabel,
    required this.buttonLabel,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD8E4F4),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            _QuizSummaryView(
              title: title,
              correctCount: correctCount,
              totalQuestions: totalQuestions,
              performanceLabel: performanceLabel,
              buttonLabel: buttonLabel,
              onContinue: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
