import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/ads/cbt_scoped_ad_manager.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/explore/cbt/back_navigation_interstitial_helper.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/cbt_study_screen.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_ad_manager.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_topic_video_screen.dart';
import 'package:linkschool/modules/explore/cbt/cbt_plans_screen.dart';
import 'package:linkschool/modules/explore/cbt/widgets/cbt_continue_ads_dialog.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_content_models.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_video_model.dart';
import 'package:linkschool/modules/providers/explore/study_topic_learning_controller.dart';
import 'package:linkschool/modules/services/cbt_subscription_service.dart';
import 'package:linkschool/modules/services/explore/study_topic_learning_store.dart';

// ---------------------------------------------------------------------------
// Flat page descriptor — one entry per subsection across all sections
// ---------------------------------------------------------------------------

class _FlatPageEntry {
  final int sectionIndex;
  final int subsectionIndex; // -1 when section has no subsections
  const _FlatPageEntry(this.sectionIndex, this.subsectionIndex);
}

// ---------------------------------------------------------------------------
// Main screen
// ---------------------------------------------------------------------------

class StudyTopicContentScreen extends StatefulWidget {
  final Map<String, dynamic> response;
  final String topicTitle;
  final bool showEntryInterstitialOnOpen;
  final String? subject;
  final List<String>? topics;
  final List<int>? topicIds;
  final int? courseId;
  final int? examTypeId;

  const StudyTopicContentScreen({
    super.key,
    required this.response,
    required this.topicTitle,
    this.showEntryInterstitialOnOpen = true,
    this.subject,
    this.topics,
    this.topicIds,
    this.courseId,
    this.examTypeId,
  });

  @override
  State<StudyTopicContentScreen> createState() =>
      _StudyTopicContentScreenState();
}

class _StudyTopicContentScreenState extends State<StudyTopicContentScreen>
    with WidgetsBindingObserver {
  late final StudyTopicLearningController _controller;
  final CbtSubscriptionService _subscriptionService = CbtSubscriptionService();
  final StudyTopicCompletionStore _completionStore =
      StudyTopicCompletionStore();
  PageController? _pageController;
  List<_FlatPageEntry> _flatPages = [];
  bool _allowRoutePop = false;
  bool _isNavigatingAway = false;
  bool _isHandlingBackNavigation = false;
  bool _hasShownEntryInterstitial = false;
  bool _shouldShowAdOnResume = false;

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

    _buildFlatPages();
    _pageController = PageController(initialPage: _currentFlatIndex);
    await _persistTopicCompletion(flatIndex: _currentFlatIndex);
    setState(() {});
  }

  void _buildFlatPages() {
    _flatPages = [];
    if (!_controller.initialized) return;
    final bundle = _controller.bundle;
    for (int sIdx = 0; sIdx < bundle.sections.length; sIdx++) {
      final section = bundle.sections[sIdx];
      if (section.subsections.isEmpty) {
        _flatPages.add(_FlatPageEntry(sIdx, -1));
      } else {
        for (int subIdx = 0; subIdx < section.subsections.length; subIdx++) {
          _flatPages.add(_FlatPageEntry(sIdx, subIdx));
        }
      }
    }
  }

  int get _totalFlatPages => _flatPages.length + 1; // +1 for completion page

  int get _currentFlatIndex {
    if (!_controller.initialized || _controller.loading) return 0;
    if (_controller.showingCompletionPage) return _flatPages.length;

    final sIdx = _controller.currentSectionIndex;
    final subIdx = _controller.currentSubsectionIndex;

    for (int i = 0; i < _flatPages.length; i++) {
      final p = _flatPages[i];
      if (p.sectionIndex == sIdx &&
          (p.subsectionIndex == subIdx || p.subsectionIndex == -1)) {
        return i;
      }
    }
    // Fallback: first page of current section
    for (int i = 0; i < _flatPages.length; i++) {
      if (_flatPages[i].sectionIndex == sIdx) return i;
    }
    return 0;
  }

  void _handleControllerUpdate() {
    if (mounted) setState(() {});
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
      if (!_isNavigatingAway && isCurrentRoute) _shouldShowAdOnResume = true;
    } else if (state == AppLifecycleState.resumed) {
      if (_shouldShowAdOnResume) {
        _shouldShowAdOnResume = false;
        if (!isCurrentRoute) return;
        StudyAdManager.instance.showAppOpenIfEligible(context: context);
      }
    }
  }

  Future<void> _goToFlatPage(int flatIndex) async {
    if (_pageController == null) return;
    final total = _totalFlatPages;
    if (total <= 0) return;

    final target = flatIndex.clamp(0, total - 1);
    await _pageController!.animateToPage(
      target,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
    await _syncControllerToFlatIndex(target);
  }

  Future<void> _syncControllerToFlatIndex(int flatIndex) async {
    if (flatIndex < _flatPages.length) {
      final p = _flatPages[flatIndex];
      await _controller.goToSection(
        p.sectionIndex,
        subsectionIndex: p.subsectionIndex < 0 ? 0 : p.subsectionIndex,
      );
    } else {
      await _controller.goToSection(
        _controller.bundle.sections.length,
        subsectionIndex: 0,
      );
    }
    await _persistTopicCompletion(flatIndex: flatIndex);
  }

  Future<void> _showEntryInterstitial() async {
    if (_hasShownEntryInterstitial || _isNavigatingAway || !mounted) return;
    _hasShownEntryInterstitial = true;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
  }

  Future<void> _handleNext() async {
    if (!_controller.initialized || _controller.loading) return;

    if (_controller.showingCompletionPage) {
      if (_controller.finalQuizCompleted ||
          _controller.bundle.finalQuiz.isEmpty) {
        await _openPractice();
      } else {
        await _openFinalQuiz();
      }
      return;
    }

    final flatIdx = _currentFlatIndex;
    if (flatIdx >= _flatPages.length) return;

    final entry = _flatPages[flatIdx];
    final section = _controller.bundle.sections[entry.sectionIndex];

    // Is there another subsection of the same section immediately after this?
    final nextFlatIdx = flatIdx + 1;
    final hasNextInSameSection = nextFlatIdx < _flatPages.length &&
        _flatPages[nextFlatIdx].sectionIndex == entry.sectionIndex;

    if (hasNextInSameSection) {
      await _goToFlatPage(nextFlatIdx);
      return;
    }

    // This is the last subsection of the section — check for pending quiz
    final sectionQuizKey = _controller.quizKeyForSection(section);
    final quizPending = section.quiz.isNotEmpty &&
        !_controller.completedSectionQuizzes.contains(sectionQuizKey);

    if (quizPending) {
      final result = await Navigator.push<StudyTopicQuizResult>(
        context,
        MaterialPageRoute(
          builder: (_) => StudyTopicQuizScreen(
            title: section.title.isNotEmpty ? section.title : widget.topicTitle,
            quizKey: sectionQuizKey,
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
    }

    await _advanceToNextSection(fromSectionIndex: entry.sectionIndex);
  }

  Future<void> _advanceToNextSection({required int fromSectionIndex}) async {
    final shouldContinue =
        await _maybePromptRewardGate(completedSectionIndex: fromSectionIndex);
    if (!shouldContinue || !mounted) return;

    final nextSectionIndex = fromSectionIndex + 1;

    if (nextSectionIndex >= _controller.bundle.sections.length) {
      await _goToFlatPage(_flatPages.length);
    } else {
      final nextFlatIdx =
          _flatPages.indexWhere((p) => p.sectionIndex == nextSectionIndex);
      await _goToFlatPage(nextFlatIdx >= 0 ? nextFlatIdx : _flatPages.length);
    }
  }

  Future<void> _handlePrevious() async {
    if (!_controller.initialized || _controller.loading) return;
    final prevFlatIndex = _currentFlatIndex - 1;
    if (prevFlatIndex >= 0) {
      await _goToFlatPage(prevFlatIndex);
    }
  }

  Future<void> _openLessonVideo() async {
    final video = _controller.bundle.lessonVideo;
    if (video == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyTopicVideoScreen(
          video: video,
        ),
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
          title: widget.topicTitle,
          quizKey: _controller.finalQuizKey,
          questions: finalQuiz,
          isFinalQuiz: true,
        ),
      ),
    );

    if (result == null || !mounted) return;
    await _controller.markFinalQuizCompleted(result);
    await _persistTopicCompletion(flatIndex: _flatPages.length);
    if (!mounted) return;
    await _goToFlatPage(_flatPages.length);
    if (!mounted) return;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
    if (!mounted) return;
    await _goToFlatPage(_flatPages.length);
  }

  bool get _hasPracticeConfig =>
      widget.subject != null &&
      widget.topics != null &&
      widget.topicIds != null &&
      widget.courseId != null &&
      widget.examTypeId != null;

  Future<void> _openPractice() async {
    if (!_hasPracticeConfig) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CBTStudyScreen(
          subject: widget.subject!,
          topics: widget.topics!,
          topicIds: widget.topicIds!,
          courseId: widget.courseId!,
          examTypeId: widget.examTypeId!,
        ),
      ),
    );
  }

  Future<void> _persistTopicCompletion({int? flatIndex}) async {
    if (!_controller.initialized || _controller.loading) return;

    final bundle = _controller.bundle;
    final topicId = bundle.topicId ??
        (widget.topicIds != null && widget.topicIds!.length == 1
            ? widget.topicIds!.first
            : null);
    final topicName = bundle.topicName.isNotEmpty
        ? bundle.topicName
        : (widget.topics != null && widget.topics!.isNotEmpty
            ? widget.topics!.first
            : widget.topicTitle);

    await _completionStore.saveCompletion(
      topicId: topicId,
      topicName: topicName,
      completionPercent: _topicCompletionPercent(flatIndex: flatIndex),
    );
  }

  double _topicCompletionPercent({int? flatIndex}) {
    if (_controller.finalQuizCompleted) return 100;

    final bundle = _controller.bundle;
    if (bundle.finalQuiz.isEmpty && _controller.showingCompletionPage) {
      return 100;
    }

    final totalContentPages = _flatPages.length;
    if (totalContentPages == 0) return 0;

    final index = (flatIndex ?? _currentFlatIndex).clamp(0, totalContentPages);
    final viewedPages = _controller.showingCompletionPage
        ? totalContentPages
        : (index + 1).clamp(0, totalContentPages);
    final contentWeight = bundle.finalQuiz.isEmpty ? 100.0 : 90.0;

    return (viewedPages / totalContentPages * contentWeight)
        .clamp(0, 100)
        .toDouble();
  }

  Future<void> _showSectionCompletionInterstitial() async {
    if (!mounted) return;
    await StudyAdManager.instance.showInterstitialIfEligible(context: context);
  }

  Future<bool> _showStudyRewardedPaywall() {
    return StudyAdManager.instance.showRewardedForPaywall(context: context);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('End study session?'),
        content: const Text(
          'Your progress will be saved. Do you want to continue studying or end this session?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep studying'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.eLearningBtnColor1,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('End session'),
          ),
        ],
      ),
    );

    return shouldEnd ?? false;
  }

  Future<bool> _maybePromptRewardGate(
      {required int completedSectionIndex}) async {
    final completedSections = completedSectionIndex + 1;
    if (completedSections < 3 || completedSections % 3 != 0) return true;

    final tier = await StudyAdManager.instance.getTier(context);
    if (tier != CbtScopedAdTier.continueWithAds) return true;
    if (!mounted) return true;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CbtContinueAdsDialog(
        title: 'Continue Lesson',
        message:
            'Choose how to keep going after this section. You can pay, watch ads, or close the lesson now.',
        submitLabel: 'Close Lesson',
        onWatchAds: () async {
          final rewarded = await StudyAdManager.instance
              .showRewardedForPaywall(context: context);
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
            return await _showStudyRewardedPaywall();
          }
          if (planResult == true) return true;
          return false;
        },
        onSubmitTest: () => Navigator.of(dialogContext).pop('close'),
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
    if (shouldResetProgress) await _controller.clearProgress();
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
    if (StudyAdManager.instance.isPresentingFullscreenAd) return;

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

  AppBar _buildAppBar({bool hasVideo = false}) {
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
          fontSize: 16,
          color: AppColors.primaryLight,
        ),
      ),
      actions: [
        if (hasVideo)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: const Icon(
                Icons.play_circle_outline_rounded,
                color: Color(0xFF005EEA),
                size: 26,
              ),
              onPressed: _openLessonVideo,
              tooltip: 'Watch lesson video',
            ),
          ),
      ],
    );
  }

  Widget _buildProgressHeader({
    required int sectionIndex,
    required int sectionCount,
    required double progress,
    required int subsectionIndex,
    required int totalSubsections,
  }) {
    final stepLabel = totalSubsections > 1
        ? '  ·  Step ${subsectionIndex + 1} of $totalSubsections'
        : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: const Color(0xFFE6EEF9),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF005EEA),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Section ${sectionIndex + 1} of $sectionCount$stepLabel',
                    style: AppTextStyles.normal600(
                      fontSize: 11,
                      color: AppColors.text7Light,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: AppTextStyles.normal700(
                      fontSize: 11,
                      color: AppColors.eLearningBtnColor1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEDF1F9)),
      ],
    );
  }

  String _nextButtonLabel() {
    if (_controller.showingCompletionPage) {
      if (_controller.bundle.finalQuiz.isEmpty ||
          _controller.finalQuizCompleted) {
        return 'Practice';
      }
      return 'Take Final Quiz';
    }

    final flatIdx = _currentFlatIndex;
    if (flatIdx >= _flatPages.length) return 'Next';

    final entry = _flatPages[flatIdx];
    final section = _controller.bundle.sections[entry.sectionIndex];

    final nextFlatIdx = flatIdx + 1;
    final hasNextInSameSection = nextFlatIdx < _flatPages.length &&
        _flatPages[nextFlatIdx].sectionIndex == entry.sectionIndex;

    if (hasNextInSameSection) return 'Next';

    // Last subsection of this section
    final sectionQuizKey = _controller.quizKeyForSection(section);
    final quizPending = section.quiz.isNotEmpty &&
        !_controller.completedSectionQuizzes.contains(sectionQuizKey);

    if (quizPending) return 'Take Section Quiz';

    final isLastSection =
        entry.sectionIndex >= _controller.bundle.sections.length - 1;
    return isLastSection ? 'Finish' : 'Next Section';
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
                        fontSize: 18, color: AppColors.textLight),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _controller.error!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.normal500(
                        fontSize: 13, color: AppColors.text7Light),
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
      final currentFlatIdx = _currentFlatIndex;
      final isCompletionPage = _controller.showingCompletionPage;
      final hasLessonVideo = bundle.lessonVideo != null;

      final totalContentFlat = _flatPages.length;
      final progress = totalContentFlat == 0
          ? 1.0
          : (currentFlatIdx / totalContentFlat).clamp(0.0, 1.0);

      final currentSection = _controller.currentSection;
      final sectionIdx = _controller.currentSectionIndex;
      final subIdx = _controller.currentSubsectionIndex;
      final subsections = currentSection?.subsections ?? [];

      scaffold = Scaffold(
        appBar: _buildAppBar(hasVideo: hasLessonVideo && !isCompletionPage),
        body: Container(
          decoration: Constants.customStudyBoxDecoration(context),
          child: Stack(
            children: [
              // Subtle background orbs
              Positioned.fill(
                child: IgnorePointer(
                  child: Stack(
                    children: [
                      Positioned(
                        top: -50,
                        right: -30,
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF4EA5FF).withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -70,
                        left: -45,
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF2AC6A3).withValues(alpha: 0.07),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                children: [
                  // Compact progress + section/subsection header
                  if (!isCompletionPage)
                    _buildProgressHeader(
                      sectionIndex: sectionIdx,
                      sectionCount: sectionCount,
                      progress: progress,
                      subsectionIndex: subIdx,
                      totalSubsections: subsections.length,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: const LinearProgressIndicator(
                              minHeight: 5,
                              value: 1.0,
                              backgroundColor: Color(0xFFE6EEF9),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF005EEA)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'All sections complete',
                              style: AppTextStyles.normal600(
                                fontSize: 11,
                                color: AppColors.text7Light,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  // Paginated subsection view
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (flatIndex) {
                        if (flatIndex < _flatPages.length) {
                          final p = _flatPages[flatIndex];
                          _controller.goToSection(
                            p.sectionIndex,
                            subsectionIndex:
                                p.subsectionIndex < 0 ? 0 : p.subsectionIndex,
                          );
                        } else {
                          _controller.goToSection(
                            _controller.bundle.sections.length,
                            subsectionIndex: 0,
                          );
                        }
                      },
                      itemCount: _totalFlatPages,
                      itemBuilder: (context, flatIndex) {
                        if (flatIndex >= _flatPages.length) {
                          final finalQuizScore = _controller
                              .scoreForQuiz(_controller.finalQuizKey);
                          return _StudyCompletionPage(
                            topicTitle: bundle.topicName.isNotEmpty
                                ? bundle.topicName
                                : widget.topicTitle,
                            sectionCount: sectionCount,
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

                        final p = _flatPages[flatIndex];
                        final section = bundle.sections[p.sectionIndex];

                        if (p.subsectionIndex < 0 ||
                            section.subsections.isEmpty) {
                          return _EmptySectionPage(sectionTitle: section.title);
                        }

                        final subsection =
                            section.subsections[p.subsectionIndex];
                        return _SubsectionPage(
                          key: PageStorageKey(
                              '${section.sectionKey}_${p.subsectionIndex}'),
                          sectionTitle: section.title,
                          subsection: subsection,
                        );
                      },
                    ),
                  ),
                  // Navigation buttons
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        if (!isCompletionPage && currentFlatIdx > 0) ...[
                          Expanded(
                            flex: 2,
                            child: OutlinedButton(
                              onPressed: _handlePrevious,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.eLearningBtnColor1,
                                side:
                                    const BorderSide(color: Color(0xFFB9CCEB)),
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
                        ],
                        Expanded(
                          flex: 3,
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
                            child: Text(_nextButtonLabel()),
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

// ---------------------------------------------------------------------------
// Single-subsection page — renders cards and media for ONE subsection
// ---------------------------------------------------------------------------

class _SubsectionPage extends StatefulWidget {
  final String sectionTitle;
  final StudyTopicSubsection subsection;

  const _SubsectionPage({
    super.key,
    required this.sectionTitle,
    required this.subsection,
  });

  @override
  State<_SubsectionPage> createState() => _SubsectionPageState();
}

class _SubsectionPageState extends State<_SubsectionPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final sub = widget.subsection;
    var animIndex = 0;
    final items = <Widget>[
      _LearningTitleHeader(
        sectionTitle: widget.sectionTitle,
        subsectionTitle: sub.title,
      ),
    ];

    for (final card in sub.cards) {
      items.add(_SectionEntrance(
        index: animIndex++,
        child: _renderCard(card),
      ));
    }

    for (final asset in sub.media) {
      items.add(_SectionEntrance(
        index: animIndex++,
        child: _MediaAssetCard(asset: asset),
      ));
    }

    if (sub.cards.isEmpty && sub.media.isEmpty) {
      items.add(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No content available.',
              style: AppTextStyles.normal500(
                  fontSize: 15, color: AppColors.text7Light),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      physics:
          const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: items,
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

class _LearningTitleHeader extends StatelessWidget {
  final String sectionTitle;
  final String subsectionTitle;

  const _LearningTitleHeader({
    required this.sectionTitle,
    required this.subsectionTitle,
  });

  @override
  Widget build(BuildContext context) {
    if (sectionTitle.isEmpty && subsectionTitle.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (sectionTitle.isNotEmpty)
            Text(
              sectionTitle,
              style: AppTextStyles.normal700(
                fontSize: 22,
                color: AppColors.textLight,
              ).copyWith(
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
          if (subsectionTitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.eLearningBtnColor1.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subsectionTitle,
                    style: AppTextStyles.normal700(
                      fontSize: 18,
                      color: AppColors.textLight,
                    ).copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.32,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty section page (section with no subsections)
// ---------------------------------------------------------------------------

class _EmptySectionPage extends StatelessWidget {
  final String sectionTitle;
  const _EmptySectionPage({required this.sectionTitle});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      physics:
          const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      children: [
        _LearningTitleHeader(
          sectionTitle: sectionTitle,
          subsectionTitle: '',
        ),
        const SizedBox(height: 64),
        const Icon(Icons.book_outlined, size: 48, color: Color(0xFF005EEA)),
        const SizedBox(height: 16),
        Text(
          'No content for this section.',
          textAlign: TextAlign.center,
          style: AppTextStyles.normal500(
              fontSize: 15, color: AppColors.text7Light),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Animated entrance wrapper
// ---------------------------------------------------------------------------

class _SectionEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _SectionEntrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index * 60).clamp(0, 600)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 14),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Card widgets
// ---------------------------------------------------------------------------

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
                      fontSize: 16, color: AppColors.textLight)
                  .copyWith(height: 1.65),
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
        colors: [Color(0xFFF3ECFF), Color(0xFFFFFFFF)],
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
                      fontSize: 16, color: AppColors.textLight)
                  .copyWith(height: 1.65),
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
              duration:
                  Duration(milliseconds: 260 + (entry.key * 60).clamp(0, 400)),
              curve: Curves.easeOut,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                    offset: Offset(0, (1 - value) * 8), child: child),
              ),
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
                          fontSize: 15, color: AppColors.textLight),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pair.description,
                      style: AppTextStyles.normal500(
                              fontSize: 14, color: AppColors.text7Light)
                          .copyWith(height: 1.6),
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
        colors: [Color(0xFFF4F8FF), Color(0xFFFFFFFF)],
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
                      fontSize: 16, color: AppColors.textLight)
                  .copyWith(height: 1.65),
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
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: AppTextStyles.normal500(
                                fontSize: 15, color: AppColors.textLight)
                            .copyWith(height: 1.6),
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
                                  child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, _, __) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: Icon(Icons.play_circle_fill_rounded,
                                    color: Color(0xFF005EEA), size: 48),
                              ),
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: asset.url,
                            fit: BoxFit.cover,
                            placeholder: (context, _) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                  child: CircularProgressIndicator()),
                            ),
                            errorWidget: (context, _, __) => Container(
                              color: const Color(0xFFEAF1FB),
                              child: const Center(
                                child: Icon(Icons.broken_image_rounded,
                                    color: Colors.grey, size: 42),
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
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 40),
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
          builder: (_) => StudyTopicVideoScreen(
            video: video,
          ),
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

// ---------------------------------------------------------------------------
// Shared small widgets
// ---------------------------------------------------------------------------

class _MediaChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _MediaChip({required this.label, required this.icon});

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
          Text(label,
              style: AppTextStyles.normal600(
                  fontSize: 12, color: AppColors.textLight)),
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
          width: 7,
          height: 7,
          margin: const EdgeInsets.only(top: 9),
          decoration: const BoxDecoration(
            color: Color(0xFF0F9D7A),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.normal500(
                    fontSize: 15, color: AppColors.textLight)
                .copyWith(height: 1.65),
          ),
        ),
      ],
    );
  }
}

class _CardTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _CardTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F8FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.eLearningBtnColor1, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.normal700(
                fontSize: 16, color: AppColors.textLight),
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Completion page
// ---------------------------------------------------------------------------

class _StudyCompletionPage extends StatelessWidget {
  final String topicTitle;
  final int sectionCount;
  final bool finalQuizCompleted;
  final int? finalQuizScore;
  final int finalQuizTotal;
  final String performanceLabel;
  final VoidCallback onTakeFinalQuiz;
  final VoidCallback onClose;

  const _StudyCompletionPage({
    required this.topicTitle,
    required this.sectionCount,
    required this.finalQuizCompleted,
    required this.finalQuizScore,
    required this.finalQuizTotal,
    required this.performanceLabel,
    required this.onTakeFinalQuiz,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final scorePercent = (finalQuizScore != null && finalQuizTotal > 0)
        ? ((finalQuizScore! / finalQuizTotal) * 100).round()
        : null;
    final perfColor = _colorForLabel(performanceLabel);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.85, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0E6BFF), Color(0xFF44B1FF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0E6BFF).withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.emoji_events_rounded,
                          color: Colors.white, size: 44),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Topic Complete!',
                      style: AppTextStyles.normal700(
                          fontSize: 24, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      topicTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.normal500(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$sectionCount ${sectionCount == 1 ? 'section' : 'sections'} studied',
                        style: AppTextStyles.normal600(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: finalQuizCompleted && finalQuizScore != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: perfColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.workspace_premium_rounded,
                                  color: perfColor, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Final Quiz',
                                    style: AppTextStyles.normal700(
                                        fontSize: 15,
                                        color: AppColors.textLight),
                                  ),
                                  Text(
                                    'Completed',
                                    style: AppTextStyles.normal500(
                                        fontSize: 12,
                                        color: AppColors.text7Light),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: perfColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$scorePercent%',
                                style: AppTextStyles.normal700(
                                    fontSize: 15, color: perfColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF3FB),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (finalQuizScore! / finalQuizTotal)
                                .clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: perfColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$finalQuizScore / $finalQuizTotal correct',
                              style: AppTextStyles.normal500(
                                  fontSize: 12, color: AppColors.text7Light),
                            ),
                            Text(
                              performanceLabel,
                              style: AppTextStyles.normal700(
                                  fontSize: 12, color: perfColor),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F4FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.quiz_rounded,
                              color: Color(0xFF005EEA), size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Final Assessment',
                                style: AppTextStyles.normal700(
                                    fontSize: 15, color: AppColors.textLight),
                              ),
                              Text(
                                finalQuizTotal == 0
                                    ? 'No quiz for this topic'
                                    : '$finalQuizTotal question${finalQuizTotal == 1 ? '' : 's'} • Test your mastery',
                                style: AppTextStyles.normal500(
                                    fontSize: 12, color: AppColors.text7Light),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 20),
            if (!finalQuizCompleted && finalQuizTotal > 0)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onTakeFinalQuiz,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.eLearningBtnColor1,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.quiz_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Take Final Quiz',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            if (!finalQuizCompleted && finalQuizTotal > 0)
              const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: finalQuizCompleted || finalQuizTotal == 0
                  ? ElevatedButton(
                      onPressed: onClose,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.eLearningBtnColor1,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Close Topic',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    )
                  : TextButton(
                      onPressed: onClose,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.text7Light,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Close for now'),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static Color _colorForLabel(String label) {
    switch (label) {
      case 'Excellent':
        return const Color(0xFF1A7F3B);
      case 'Good':
        return const Color(0xFF005EEA);
      case 'Keep going':
        return const Color(0xFFE07B00);
      default:
        return const Color(0xFFE53935);
    }
  }
}

// ---------------------------------------------------------------------------
// Image viewer
// ---------------------------------------------------------------------------

class _StudyImageViewerScreen extends StatelessWidget {
  final String url;
  final String title;
  const _StudyImageViewerScreen({required this.url, required this.title});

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
                size: 48),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quiz screen
// ---------------------------------------------------------------------------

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
  final Map<int, List<int>> _optionOrderByQuestion = <int, List<int>>{};
  bool _showSummary = false;

  StudyTopicQuizQuestion get _currentQuestion =>
      widget.questions[_currentIndex];

  int get _correctCount {
    var correct = 0;
    for (final entry in _answers.entries) {
      if (entry.value == widget.questions[entry.key].correctAnswerIndex) {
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

  List<int> _optionOrderForQuestion(int questionIndex) {
    return _optionOrderByQuestion.putIfAbsent(questionIndex, () {
      final question = widget.questions[questionIndex];
      final order =
          List<int>.generate(question.options.length, (index) => index);
      order.shuffle();
      return order;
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

    setState(() {
      _showSummary = true;
    });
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
    return Scaffold(
      appBar: Constants.customAppBar(
        context: context,
        showBackButton: !_showSummary,
        title: _showSummary
            ? (widget.isFinalQuiz ? 'Final Quiz' : '${widget.title} Quiz')
            : widget.title,
        showBackgroundIllustration: false,
      ),
      body: Container(
        decoration: Constants.customStudyBoxDecoration(context),
        child: SafeArea(
          top: false,
          child: _showSummary
              ? _QuizResultPage(
                  isFinalQuiz: widget.isFinalQuiz,
                  sectionTitle: widget.title,
                  correctCount: _correctCount,
                  totalQuestions: widget.questions.length,
                  performanceLabel: _performanceLabel(),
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
                              minHeight: 6,
                              value: widget.questions.isEmpty
                                  ? 0
                                  : (_currentIndex + 1) /
                                      widget.questions.length,
                              backgroundColor: const Color(0xFFE6EEF9),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF005EEA)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Question ${_currentIndex + 1} of ${widget.questions.length}',
                            style: AppTextStyles.normal600(
                                fontSize: 12, color: AppColors.text7Light),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) {
                          final offset = Tween<Offset>(
                            begin: const Offset(0.06, 0),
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
                              parent: AlwaysScrollableScrollPhysics()),
                          children: [
                            _QuestionCard(
                              question: _currentQuestion,
                              selectedAnswer: _answers[_currentIndex],
                              optionOrder:
                                  _optionOrderForQuestion(_currentIndex),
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
                          if (_currentIndex > 0) ...[
                            Expanded(
                              flex: 2,
                              child: OutlinedButton(
                                onPressed: () => setState(() {
                                  _currentIndex -= 1;
                                }),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.eLearningBtnColor1,
                                  side: const BorderSide(
                                      color: Color(0xFFB9CCEB)),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            flex: 3,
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
                              child: Text(
                                _currentIndex == widget.questions.length - 1
                                    ? 'See Results'
                                    : 'Next',
                              ),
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

// ---------------------------------------------------------------------------
// Quiz result page
// ---------------------------------------------------------------------------

class _QuizResultPage extends StatelessWidget {
  final bool isFinalQuiz;
  final String sectionTitle;
  final int correctCount;
  final int totalQuestions;
  final String performanceLabel;
  final VoidCallback onContinue;

  const _QuizResultPage({
    required this.isFinalQuiz,
    required this.sectionTitle,
    required this.correctCount,
    required this.totalQuestions,
    required this.performanceLabel,
    required this.onContinue,
  });

  static Color _colorForLabel(String label) {
    switch (label) {
      case 'Excellent':
        return const Color(0xFF1A7F3B);
      case 'Good':
        return const Color(0xFF005EEA);
      case 'Keep going':
        return const Color(0xFFE07B00);
      default:
        return const Color(0xFFE53935);
    }
  }

  static String _emojiForLabel(String label) {
    switch (label) {
      case 'Excellent':
        return '🏆';
      case 'Good':
        return '👍';
      case 'Keep going':
        return '💪';
      default:
        return '📖';
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = totalQuestions > 0 ? correctCount / totalQuestions : 0.0;
    final pct = (percentage * 100).round();
    final color = _colorForLabel(performanceLabel);
    final emoji = _emojiForLabel(performanceLabel);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: percentage),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => CircularProgressIndicator(
                        value: value,
                        strokeWidth: 11,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xFFE8EFF9),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(height: 2),
                      Text(
                        '$pct%',
                        style: AppTextStyles.normal700(
                          fontSize: 26,
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Text(
                performanceLabel,
                style: AppTextStyles.normal700(fontSize: 14, color: color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFinalQuiz ? 'Final Quiz Complete!' : 'Section Quiz Complete',
              style: AppTextStyles.normal700(
                  fontSize: 22, color: AppColors.textLight),
              textAlign: TextAlign.center,
            ),
            if (sectionTitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                sectionTitle,
                style: AppTextStyles.normal500(
                    fontSize: 13, color: AppColors.text7Light),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StatColumn(
                    label: 'Correct',
                    value: '$correctCount',
                    color: const Color(0xFF1A7F3B),
                  ),
                  Container(
                      width: 1, height: 36, color: const Color(0xFFE6EEF9)),
                  _StatColumn(
                    label: 'Total',
                    value: '$totalQuestions',
                    color: AppColors.textLight,
                  ),
                  Container(
                      width: 1, height: 36, color: const Color(0xFFE6EEF9)),
                  _StatColumn(
                    label: 'Wrong',
                    value: '${totalQuestions - correctCount}',
                    color: const Color(0xFFE53935),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.eLearningBtnColor1,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  isFinalQuiz ? 'Done' : 'Continue Studying',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.normal700(fontSize: 24, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.normal500(
              fontSize: 12, color: AppColors.text7Light),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Question card
// ---------------------------------------------------------------------------

class _QuestionCard extends StatelessWidget {
  final StudyTopicQuizQuestion question;
  final int? selectedAnswer;
  final List<int> optionOrder;
  final int questionIndex;
  final int totalQuestions;
  final ValueChanged<int> onSelect;

  const _QuestionCard({
    required this.question,
    required this.selectedAnswer,
    required this.optionOrder,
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
                    '${questionIndex + 1} / $totalQuestions',
                    style: AppTextStyles.normal600(
                        fontSize: 12, color: AppColors.text7Light),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                question.questionText,
                style: AppTextStyles.normal700(
                    fontSize: 17, color: AppColors.textLight),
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
                style: AppTextStyles.normal600(
                    fontSize: 13, color: AppColors.text7Light),
              ),
              const SizedBox(height: 12),
              ...optionOrder.map((optionIndex) {
                final option = question.options[optionIndex];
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
              isCorrect: isCorrect, explanation: question.explanation),
        ],
      ],
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  final bool isCorrect;
  final String explanation;

  const _ExplanationCard({required this.isCorrect, required this.explanation});

  @override
  Widget build(BuildContext context) {
    return _BaseCard(
      accent: isCorrect ? const Color(0xFF4CAF50) : const Color(0xFFE57373),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color:
                  isCorrect ? const Color(0xFFEAF8F0) : const Color(0xFFFFEEF0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCorrect ? Icons.check_circle_rounded : Icons.info_rounded,
              color:
                  isCorrect ? const Color(0xFF1A7F3B) : const Color(0xFFC62828),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrect ? 'Correct!' : 'Explanation',
                  style: AppTextStyles.normal700(
                      fontSize: 14, color: AppColors.textLight),
                ),
                const SizedBox(height: 6),
                Text(
                  explanation,
                  style: AppTextStyles.normal500(
                          fontSize: 13, color: AppColors.text7Light)
                      .copyWith(height: 1.5),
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
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 10),
            ] else ...[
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
            ],
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.normal500(
                        fontSize: 14, color: AppColors.textLight)
                    .copyWith(height: 1.5),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.normal700(
            fontSize: 10, color: AppColors.eLearningBtnColor1),
      ),
    );
  }
}
