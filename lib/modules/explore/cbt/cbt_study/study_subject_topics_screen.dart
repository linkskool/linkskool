import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/constants.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/ads/cbt_scoped_ad_manager.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/cbt_study_screen.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_ad_manager.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/study_topic_actions_screen.dart';
import 'package:linkschool/modules/explore/cbt/cbt_study/models/study_session_stats.dart';
import 'package:linkschool/modules/model/explore/home/subject_model.dart';
import 'package:linkschool/modules/model/explore/study/topic_model.dart';
import 'package:linkschool/modules/providers/explore/subject_topic_provider.dart';
import 'package:linkschool/modules/providers/explore/topic_content_provider.dart';
import 'package:linkschool/modules/services/study_history_service.dart';
import 'package:linkschool/modules/widgets/network_dialog.dart';
import 'package:provider/provider.dart';

class StudySubjectTopicsScreen extends StatefulWidget {
  final SubjectModel subject;
  final int examTypeId;

  const StudySubjectTopicsScreen({
    super.key,
    required this.subject,
    required this.examTypeId,
  });

  @override
  State<StudySubjectTopicsScreen> createState() =>
      _StudySubjectTopicsScreenState();
}

class _StudySubjectTopicsScreenState extends State<StudySubjectTopicsScreen>
    with WidgetsBindingObserver {
  final StudyHistoryService _historyService = StudyHistoryService();

  int? _selectedTopicId;
  final Map<int, double> _topicCompletion = <int, double>{};
  bool _historyLoaded = false;
  bool _initialTopicsLoadPending = true;
  bool _isNavigatingAway = false;
  bool _shouldShowAdOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StudyAdManager.instance.warmUpStudyAds(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadTopics();
      _loadHistory();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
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

  Future<void> _loadTopics() async {
    final canUseNetwork = await NetworkDialog.ensureOnline(context);
    if (!canUseNetwork || !mounted) {
      if (mounted) {
        setState(() {
          _initialTopicsLoadPending = false;
        });
      }
      return;
    }

    final provider = context.read<SubjectTopicsProvider>();
    try {
      await provider.loadTopics(
        courseId: int.tryParse(widget.subject.id) ?? 0,
        examTypeId: widget.examTypeId,
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _initialTopicsLoadPending = false;
      });
    }

    if (!mounted) return;
    _recalculateCompletion();
  }

  Future<void> _loadHistory() async {
    await _historyService.getStudyHistory();
    if (!mounted) return;

    setState(() {
      _historyLoaded = true;
    });
    _recalculateCompletion();
  }

  Future<void> _refreshTopics() async {
    await Future.wait<void>([
      _loadTopics(),
      _loadHistory(),
    ]);
  }

  Future<List<StudySessionStats>> _subjectHistory() async {
    final history = await _historyService.getStudyHistory();
    final normalizedSubject = normalizeStudySubject(widget.subject.name);
    return history
        .where((session) =>
            normalizeStudySubject(session.subject) == normalizedSubject)
        .toList(growable: false);
  }

  Future<void> _recalculateCompletion() async {
    final categories =
        context.read<SubjectTopicsProvider>().topicsData ?? const <TopicCategory>[];
    if (categories.isEmpty) return;

    final history = await _subjectHistory();
    final completionByKey = _computeTopicCompletion(history);

    final topicCompletion = <int, double>{};
    for (final category in categories) {
      for (final topic in category.topics) {
        final keyById = _topicKey(topicId: topic.topicId);
        final keyByName = _topicKey(topicName: topic.topicName);
        topicCompletion[topic.topicId] =
            completionByKey[keyById] ?? completionByKey[keyByName] ?? 0;
      }
    }

    if (!mounted) return;
    setState(() {
      _topicCompletion
        ..clear()
        ..addAll(topicCompletion);
    });
  }

  Map<String, double> _computeTopicCompletion(
      List<StudySessionStats> sessions) {
    final answeredByTopic = <String, int>{};
    final correctByTopic = <String, int>{};

    for (final session in sessions) {
      for (final topic in session.topicProgressList) {
        final byIdKey = _topicKey(topicId: topic.topicId);
        answeredByTopic[byIdKey] =
            (answeredByTopic[byIdKey] ?? 0) + topic.questionsAnswered;
        correctByTopic[byIdKey] =
            (correctByTopic[byIdKey] ?? 0) + topic.correctAnswers;

        final byNameKey = _topicKey(topicName: topic.topicName);
        answeredByTopic[byNameKey] =
            (answeredByTopic[byNameKey] ?? 0) + topic.questionsAnswered;
        correctByTopic[byNameKey] =
            (correctByTopic[byNameKey] ?? 0) + topic.correctAnswers;
      }
    }

    final completion = <String, double>{};
    for (final key in answeredByTopic.keys) {
      final answered = answeredByTopic[key] ?? 0;
      final correct = correctByTopic[key] ?? 0;
      if (answered <= 0) {
        completion[key] = 0;
        continue;
      }

      final accuracy = correct / answered;
      final coverage = (answered / 20).clamp(0, 1).toDouble();
      final score = ((coverage * 0.6) + (accuracy * 0.4)) * 100;
      completion[key] = score.clamp(0, 100);
    }

    return completion;
  }

  String _topicKey({int? topicId, String? topicName}) {
    if (topicId != null && topicId > 0) {
      return 'id:$topicId';
    }
    return 'name:${(topicName ?? '').trim().toUpperCase()}';
  }

  int get _completedTopicsCount =>
      _topicCompletion.values.where((v) => v >= 80).length;

  Future<void> _startPracticeForTopic(Topic topic) async {
    await StudyAdManager.instance.showIfEligible(
      context: context,
      trigger: CbtScopedAdTrigger.topicStart,
    );
    if (!mounted) return;

    _isNavigatingAway = true;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CBTStudyScreen(
          subject: widget.subject.name,
          topics: [topic.topicName],
          topicIds: [topic.topicId],
          courseId: int.tryParse(widget.subject.id) ?? 0,
          examTypeId: widget.examTypeId,
        ),
      ),
    ).then((_) {
      _isNavigatingAway = false;
    });
  }

  void _openTopicActions(Topic topic) {
    setState(() {
      _selectedTopicId = topic.topicId;
    });

    context.read<TopicContentProvider>().loadContent(topic.topicId);

    _isNavigatingAway = true;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyTopicActionsScreen(
          topicTitle: topic.topicName,
          subject: widget.subject.name,
          topics: <String>[topic.topicName],
          topicIds: [topic.topicId],
          courseId: int.tryParse(widget.subject.id) ?? 0,
          examTypeId: widget.examTypeId,
          onPracticeTap: () async {
            Navigator.pop(context);
            await _startPracticeForTopic(topic);
          },
        ),
      ),
    ).then((_) {
      _isNavigatingAway = false;
    });
  }

  List<Object> _flattenItems(List<TopicCategory> categories) {
    final items = <Object>[];
    for (final category in categories) {
      items.add(category);
      items.addAll(category.topics);
    }
    return items;
  }

  List<Widget> _buildContentSlivers(List<TopicCategory> categories) {
    final items = _flattenItems(categories);
    final totalTopics = categories.fold<int>(0, (sum, c) => sum + c.topics.length);

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: _buildStatsCard(totalTopics: totalTopics),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            if (item is TopicCategory) {
              return _buildCategoryHeader(item);
            } else if (item is Topic) {
              return _buildTopicTile(item);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    ];
  }

  Widget _buildCategoryHeader(TopicCategory category) {
    final name = (category.categoryName?.isNotEmpty ?? false)
        ? category.categoryName!
        : 'General';
    final count = category.topics.length;

    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.eLearningBtnColor1,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: AppTextStyles.normal700(
                fontSize: 14,
                color: AppColors.textLight,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.eLearningBtnColor1.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count ${count == 1 ? "topic" : "topics"}',
              style: AppTextStyles.normal500(
                fontSize: 11,
                color: AppColors.eLearningBtnColor1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicTile(Topic topic) {
    final isSelected = _selectedTopicId == topic.topicId;
    final completion = _topicCompletion[topic.topicId] ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _TopicTile(
        title: topic.topicName,
        completionPercent: completion,
        selected: isSelected,
        onTap: () => _openTopicActions(topic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectName = _titleCase(widget.subject.name);

    return Scaffold(
      appBar: Constants.customAppBar(
        context: context,
        showBackButton: true,
        title: subjectName,
        showBackgroundIllustration: false,
      ),
      body: Container(
        decoration: Constants.customStudyBoxDecoration(context),
        child: Consumer<SubjectTopicsProvider>(
          builder: (context, topicsProvider, _) {
            final categories =
                topicsProvider.topicsData ?? const <TopicCategory>[];

            return RefreshIndicator(
              color: AppColors.eLearningBtnColor1,
              onRefresh: _refreshTopics,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  if (_initialTopicsLoadPending ||
                      topicsProvider.loading ||
                      !_historyLoaded)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (topicsProvider.error != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildErrorState(topicsProvider.error!),
                    )
                  else if (categories.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(),
                    )
                  else
                    ..._buildContentSlivers(categories),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatsCard({required int totalTopics}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.track_changes_rounded,
            color: AppColors.eLearningBtnColor1,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Topics complete: $_completedTopicsCount/$totalTopics',
              style: AppTextStyles.normal600(
                fontSize: 14,
                color: AppColors.textLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 10),
            Text(
              'Could not load topics',
              style: AppTextStyles.normal700(
                fontSize: 18,
                color: AppColors.textLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: AppTextStyles.normal400(
                fontSize: 13,
                color: AppColors.text7Light,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _loadTopics,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.eLearningBtnColor1,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text(
        'No topics available for this subject yet.',
        style: AppTextStyles.normal600(
          fontSize: 14,
          color: AppColors.text7Light,
        ),
      ),
    );
  }

  String _titleCase(String input) {
    if (input.isEmpty) return input;
    return input.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
}

class _TopicTile extends StatelessWidget {
  final String title;
  final double completionPercent;
  final bool selected;
  final VoidCallback onTap;

  const _TopicTile({
    required this.title,
    required this.completionPercent,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final percent = completionPercent.clamp(0, 100);
    final progressValue = percent / 100;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.eLearningBtnColor1.withValues(alpha: 0.4)
                  : Colors.black.withValues(alpha: 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? AppColors.eLearningBtnColor1
                      : AppColors.eLearningBtnColor1.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.normal600(
                    fontSize: 14,
                    color: AppColors.textLight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 42,
                height: 42,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progressValue,
                      strokeWidth: 4.5,
                      backgroundColor:
                          AppColors.eLearningBtnColor1.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.eLearningBtnColor1,
                      ),
                    ),
                    Center(
                      child: Text(
                        '${percent.toStringAsFixed(0)}%',
                        style: AppTextStyles.normal600(
                          fontSize: 9,
                          color: AppColors.textLight,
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
