import 'package:flutter/material.dart';
import 'dart:async';
import 'package:linkschool/modules/model/explore/cohorts/cohort_model.dart';
import 'package:linkschool/modules/explore/providers/cbt_user_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/enrollment_provider.dart';
import 'package:linkschool/modules/explore/services/courses/cohort_service.dart';
import 'course_content_screen.dart';
import 'course_payment_availability.dart';
import 'course_waiting_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:linkschool/modules/explore/providers/courses/cohort_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:linkschool/modules/widgets/network_dialog.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CourseDetailsScreen extends StatefulWidget {
  final int? cohortId;
  final String slug;

  const CourseDetailsScreen({
    super.key,
    required this.cohortId,
    required this.slug,
  });

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  late CohortProvider _cohortProvider;
  int? _profileId;
  String? _email;

  @override
  void initState() {
    super.initState();
    _cohortProvider = CohortProvider(CohortService());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadCohort());
      unawaited(_resolveUserNames());
    });
  }

  Future<void> _loadCohort() async {
    final slug = widget.slug.trim();
    final canUseNetwork = await NetworkDialog.ensureOnline(context);
    if (!canUseNetwork || !mounted) return;
    await _cohortProvider.loadCohort(slug);
  }

  Future<void> _resolveUserNames() async {
    if (!mounted) return;
    final user =
        Provider.of<CbtUserProvider>(context, listen: false).currentUser;
    if (user == null) return;
    _email = user.email;

    final prefs = await SharedPreferences.getInstance();
    final savedProfileId = prefs.getInt('active_profile_id');
    if (savedProfileId != null) {
      _profileId = savedProfileId;
      return;
    }

    if (user.profiles.isNotEmpty) {
      _profileId = user.profiles.first.id;
    }
  }

  Future<void> _ensureProfileContext() async {
    if (_profileId != null && _email != null) return;
    await _resolveUserNames();
  }

  // ---------------------------------------------------------------------------
  // Enrollment
  // ---------------------------------------------------------------------------

  Future<void> _handleFreeEnrollment(
    CohortModel cohort,
    EnrollmentProvider enrollmentProvider,
  ) async {
    await _ensureProfileContext();
    try {
      final response = await enrollmentProvider.enrollUser(
          _buildEnrollmentData(cohort, 'free'), cohort.id.toString());
      if (!mounted) return;
      final nextAction =
          (response['data'] as Map<String, dynamic>?)?['nextAction'] as String?;
      if (nextAction == null) return;
      _navigateAfterEnrollment(cohort, nextAction);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enrollment failed: $e')));
    }
  }

  Future<void> _handleTrialEnrollment(
    CohortModel cohort,
    EnrollmentProvider enrollmentProvider,
  ) async {
    await _ensureProfileContext();
    try {
      final response = await enrollmentProvider.enrollUser(
          _buildEnrollmentData(cohort, 'trial'), cohort.id.toString());
      if (!mounted) return;
      final nextAction =
          (response['data'] as Map<String, dynamic>?)?['nextAction'] as String?;
      if (nextAction == null) return;
      _navigateAfterEnrollment(cohort, nextAction);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enrollment failed: $e')));
    }
  }

  Future<void> _handlePaidEnrollment(
    CohortModel cohort,
    EnrollmentProvider enrollmentProvider,
  ) async {
    if (CoursePaymentAvailability.paymentsDisabled) {
      CoursePaymentAvailability.showUnavailableMessage(context);
      return;
    }

    await _ensureProfileContext();
    try {
      // Step 1: enroll
      final enrollResponse = await enrollmentProvider.enrollUser(
          _buildEnrollmentData(cohort, 'paid'), cohort.id.toString());
      if (!mounted) return;

      final enrollData = enrollResponse['data'] as Map<String, dynamic>?;
      final nextAction = enrollData?['nextAction'] as String?;

      if (nextAction != 'payment') {
        _navigateAfterEnrollment(cohort, nextAction ?? 'content');
        return;
      }

      // Step 2: initiate mobile payment
      final paymentResponse = await enrollmentProvider.initiateMobilePayment({
        'profile_id': _profileId,
        'cohort_id': cohort.id,
        'course_id': cohort.courseId,
        'email': _email,
        'program_id': cohort.programId,
      }, cohort.id.toString());
      if (!mounted) return;

      final paymentData = paymentResponse['data'] as Map<String, dynamic>?;
      final paymentUrl = paymentData?['payment_url'] as String?;
      final reference = paymentData?['reference'] as String?;

      if (paymentUrl == null || reference == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to initialize payment.')));
        return;
      }

      // Step 3: open WebView
      await _openPaymentWebView(paymentUrl);
      if (!mounted) return;

      // Step 4: check status
      final statusResponse =
          await enrollmentProvider.checkCheckoutStatus(reference);
      if (!mounted) return;

      final statusNextAction = (statusResponse['data']
          as Map<String, dynamic>?)?['nextAction'] as String?;

      if (statusNextAction == null || statusNextAction == 'payment') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Payment not completed. Please try again.')));
        return;
      }

      _navigateAfterEnrollment(cohort, statusNextAction);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enrollment failed: $e')));
    }
  }

  Future<void> _openPaymentWebView(String paymentUrl) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EnrollmentPaymentWebViewScreen(paymentUrl: paymentUrl),
    ));
  }

  Map<String, dynamic> _buildEnrollmentData(
      CohortModel cohort, String enrollmentType) {
    return {
      'profile_id': _profileId,
      'course_id': cohort.courseId,
      'course_name': cohort.courseName,
      'cohort_name': cohort.title,
      'program_id': cohort.programId,
      'cohort_id': cohort.id,
      'enrollment_type': enrollmentType,
    };
  }

  void _navigateAfterEnrollment(CohortModel cohort, String nextAction) {
    if (nextAction == 'waiting') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              CourseWaitingScreen(cohortId: cohort.id, slug: cohort.slug),
        ),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CourseContentScreen(cohortId: cohort.id, slug: cohort.slug),
      ),
    );
  }

  void _navigateToCourse(CohortModel cohort) {
    final startDate = _parseDateTime(cohort.startDate);
    if (startDate != null && DateTime.now().isBefore(startDate)) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              CourseWaitingScreen(cohortId: cohort.id, slug: cohort.slug),
        ),
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CourseContentScreen(cohortId: cohort.id, slug: cohort.slug),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CohortProvider>.value(
      value: _cohortProvider,
      child: Consumer<CohortProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return _LoadingScaffold();

          if (provider.error != null) {
            return _ErrorScaffold(
              message: provider.error!,
              onRetry: _loadCohort,
            );
          }

          final cohort = provider.cohort;
          if (cohort == null) return _LoadingScaffold();

          return _CourseDetailsBody(
            cohort: cohort,
            onFreeEnroll: (ep) => _handleFreeEnrollment(cohort, ep),
            onTrialEnroll: (ep) => _handleTrialEnrollment(cohort, ep),
            onPaidEnroll: (ep) => _handlePaidEnrollment(cohort, ep),
            onNavigateToContent: () => _navigateToCourse(cohort),
            onRetry: _loadCohort,
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// _CourseDetailsBody
// ---------------------------------------------------------------------------

class _CourseDetailsBody extends StatelessWidget {
  final CohortModel cohort;
  final void Function(EnrollmentProvider) onFreeEnroll;
  final void Function(EnrollmentProvider) onTrialEnroll;
  final void Function(EnrollmentProvider) onPaidEnroll;
  final VoidCallback onNavigateToContent;
  final VoidCallback onRetry;

  const _CourseDetailsBody({
    required this.cohort,
    required this.onFreeEnroll,
    required this.onTrialEnroll,
    required this.onPaidEnroll,
    required this.onNavigateToContent,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final enrollmentProvider = Provider.of<EnrollmentProvider>(context);

    final isFree = cohort.isFree == 1;
    final trialType = cohort.trialType.toLowerCase();
    final trialValue = cohort.trialValue;
    final hasValidTrial =
        trialValue > 0 && (trialType == 'views' || trialType == 'days');
    final displayCost = _formatCostDisplay(cohort.cost);
    final discountLabel = _formatDiscount(cohort.discount);
    final discountedCost = (discountLabel != null && !isFree)
        ? _applyDiscount(cohort.cost, cohort.discount)
        : null;

    final imageUrl = cohort.imageUrl.isNotEmpty ? cohort.imageUrl : '';
    final videoUrl = _normalizeOptionalValue(cohort.videoUrl);

    final enrollmentDeadline = _parseDateTime(cohort.enrollmentDeadline);
    final isSelfPaced = _isSelfPaced(cohort.learningType);
    final isEnrollmentClosed = enrollmentDeadline != null &&
        enrollmentDeadline.isBefore(DateTime.now()) &&
        !isSelfPaced;

    final paymentsDisabled = CoursePaymentAvailability.paymentsDisabled;
    final showDualButtons =
        !paymentsDisabled && !isFree && hasValidTrial && !cohort.hasEnrolled;
    final sponsor = cohort.sponsor ?? cohort.courseName;

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        color: const Color(0xFFFFA500),
        onRefresh: () async => onRetry(),
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                // ── App bar ──────────────────────────────────────────────
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  scrolledUnderElevation: 1,
                  shadowColor: Colors.black12,
                  iconTheme: const IconThemeData(color: Colors.black87),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // ── Hero image / video ───────────────────────────────────
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 240,
                    child: _CourseMediaPlayer(
                      videoUrl: videoUrl,
                      imageUrl: imageUrl,
                    ),
                  ),
                ),

                // ── Content ──────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Course title
                        Text(
                          cohort.courseName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Meta chips row
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (isFree)
                              _MetaChip(
                                label: 'Free',
                                icon: Icons.check_circle_outline,
                                color: const Color(0xFF10B981),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              )
                            else if (!paymentsDisabled) ...[
                              if (discountedCost != null) ...[
                                _MetaChip(
                                  label: discountedCost,
                                  icon: Icons.local_offer_outlined,
                                  color: const Color(0xFFF59E0B),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                                _StrikethroughPriceBadge(original: displayCost),
                              ] else
                                _MetaChip(
                                  label: displayCost,
                                  icon: Icons.local_offer_outlined,
                                  color: const Color(0xFFF59E0B),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              if (discountLabel != null)
                                _MetaChip(
                                  label: '$discountLabel OFF',
                                  icon: Icons.percent,
                                  color: const Color(0xFFEF4444),
                                ),
                            ] else
                              const _MetaChip(
                                label: 'Enrollment Paused',
                                icon: Icons.lock_clock_outlined,
                                color: Color(0xFFF59E0B),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            _MetaChip(
                              label: _formatLearningType(cohort.learningType),
                              icon: Icons.school_outlined,
                              color: const Color(0xFF6366F1),
                            ),
                            if (cohort.deliveryMode.isNotEmpty)
                              _MetaChip(
                                label: _capitalize(cohort.deliveryMode),
                                icon: cohort.deliveryMode
                                        .toLowerCase()
                                        .contains('virtual')
                                    ? Icons.videocam_outlined
                                    : Icons.location_on_outlined,
                                color: const Color(0xFF06B6D4),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Sponsor row
                        _SponsorRow(sponsor: sponsor),
                        const SizedBox(height: 24),
                        const Divider(height: 1),
                        const SizedBox(height: 24),

                        // About this course
                        _SectionHeader(title: 'About this course'),
                        const SizedBox(height: 10),
                        _AboutCourseText(
                          content: cohort.courseDescription.isNotEmpty
                              ? cohort.courseDescription
                              : cohort.description,
                        ),
                        const SizedBox(height: 28),

                        // What you'll learn
                        if (cohort.benefits.isNotEmpty) ...[
                          _SectionHeader(title: "What you'll learn"),
                          const SizedBox(height: 12),
                          _BenefitsBlock(html: cohort.benefits),
                          const SizedBox(height: 28),
                        ],

                        // Cohort timeline
                        _SectionHeader(title: 'Cohort timeline'),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.play_circle_outline,
                                label: 'Start date',
                                value: _formatDate(cohort.startDate),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.flag_outlined,
                                label: 'End date',
                                value: _formatDate(cohort.endDate),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.access_time_outlined,
                                label: 'Enrollment closes',
                                value: enrollmentDeadline != null
                                    ? _formatShortDate(enrollmentDeadline)
                                    : 'Open',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _InfoCard(
                                icon: Icons.person_outline,
                                label: 'Instructor',
                                value: cohort.instructorName?.isNotEmpty == true
                                    ? cohort.instructorName!
                                    : 'Self-paced',
                              ),
                            ),
                          ],
                        ),

                        if (isEnrollmentClosed) ...[
                          const SizedBox(height: 16),
                          _EnrollmentClosedBanner(
                            deadline: enrollmentDeadline,
                          ),
                        ],
                        const SizedBox(height: 28),

                        // Pricing (only for paid)
                        if (!isFree && !paymentsDisabled) ...[
                          _SectionHeader(title: 'Pricing'),
                          const SizedBox(height: 14),
                          _PricingTable(
                            displayCost: displayCost,
                            discountLabel: discountLabel,
                            trialType: trialType,
                            trialValue: trialValue,
                            hasValidTrial: hasValidTrial,
                          ),
                          const SizedBox(height: 28),
                        ],

                        // WhatsApp group
                        if (cohort.whatsappGroupLink?.isNotEmpty == true) ...[
                          _WhatsAppBanner(link: cohort.whatsappGroupLink!),
                          const SizedBox(height: 28),
                        ],

                        // Space for sticky button
                        const SizedBox(height: 90),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Sticky bottom CTA ─────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _StickyBottomBar(
                cohort: cohort,
                isFree: isFree,
                hasValidTrial: hasValidTrial,
                isEnrollmentClosed: isEnrollmentClosed,
                showDualButtons: showDualButtons,
                paymentsDisabled: paymentsDisabled,
                displayCost: discountedCost ?? displayCost,
                enrollmentProvider: enrollmentProvider,
                onFreeEnroll: () => onFreeEnroll(enrollmentProvider),
                onTrialEnroll: () => onTrialEnroll(enrollmentProvider),
                onPaidEnroll: () => onPaidEnroll(enrollmentProvider),
                onContinue: onNavigateToContent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small widgets
// ---------------------------------------------------------------------------

class _LoadingScaffold extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFFFFA500)),
      ),
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorScaffold({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 56, color: Colors.redAccent),
              const SizedBox(height: 16),
              const Text(
                'Failed to load course details',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFA500),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Try again',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SponsorRow extends StatelessWidget {
  final String sponsor;

  const _SponsorRow({required this.sponsor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFA500), Color(0xFFFF6B00)],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Text(
              'B',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sponsor,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              Text(
                'Powered By Digital Dreams',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final double fontSize;
  final FontWeight fontWeight;

  const _MetaChip({
    required this.label,
    required this.icon,
    required this.color,
    this.fontSize = 12,
    this.fontWeight = FontWeight.w600,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StrikethroughPriceBadge extends StatelessWidget {
  final String original;

  const _StrikethroughPriceBadge({required this.original});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        original,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade500,
          decoration: TextDecoration.lineThrough,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Colors.black87,
      ),
    );
  }
}

class _AboutCourseText extends StatelessWidget {
  final String content;

  const _AboutCourseText({required this.content});

  @override
  Widget build(BuildContext context) {
    return Text(
      _plainText(content),
      style: TextStyle(
        fontSize: 16,
        color: Colors.grey.shade800,
        height: 1.7,
        fontWeight: FontWeight.w400,
      ),
    );
  }
}

class _BenefitsBlock extends StatelessWidget {
  final String html;

  const _BenefitsBlock({required this.html});

  @override
  Widget build(BuildContext context) {
    final points = _benefitPoints(html);
    if (points.isEmpty) return const SizedBox.shrink();

    return Column(
      children: points
          .map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BenefitHighlightCard(text: point),
            ),
          )
          .toList(),
    );
  }
}

class _BenefitHighlightCard extends StatelessWidget {
  final String text;

  const _BenefitHighlightCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F7EF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 15,
              color: Color(0xFF10B981),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14.5,
                color: Color(0xFF374151),
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

List<String> _benefitPoints(String raw) {
  final liMatches = RegExp(
    r'<li[^>]*>(.*?)</li>',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(raw);

  final sourcePoints = liMatches.isNotEmpty
      ? liMatches.map((match) => match.group(1) ?? '')
      : _plainText(raw).split(RegExp(r'(?:\n+|[•\u2022]|;\s+|(?<=[.!?])\s+)'));

  return sourcePoints
      .map(_plainText)
      .map((point) => point.trim())
      .where((point) => point.length > 2)
      .toList();
}

String _plainText(String raw) {
  var text = raw
      .replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n')
      .replaceAll(
          RegExp(r'</\s*(p|div|li|ul|ol|h[1-6])\s*>', caseSensitive: false),
          '\n')
      .replaceAll(RegExp(r'<[^>]+>'), ' ');

  text = _decodeHtmlEntities(text);
  return text
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n\s+'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String _decodeHtmlEntities(String text) {
  return text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&rsquo;', "'")
      .replaceAll('&lsquo;', "'")
      .replaceAll('&rdquo;', '"')
      .replaceAll('&ldquo;', '"');
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoCard(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnrollmentClosedBanner extends StatelessWidget {
  final DateTime deadline;

  const _EnrollmentClosedBanner({required this.deadline});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Text(
        'Enrollment closed on ${DateFormat('d MMM, yyyy').format(deadline)}.',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFB91C1C),
        ),
      ),
    );
  }
}

class _PricingTable extends StatelessWidget {
  final String displayCost;
  final String? discountLabel;
  final String trialType;
  final int trialValue;
  final bool hasValidTrial;

  const _PricingTable({
    required this.displayCost,
    required this.discountLabel,
    required this.trialType,
    required this.trialValue,
    required this.hasValidTrial,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PricingRow(label: 'Cost', value: displayCost),
        if (discountLabel != null)
          _PricingRow(label: 'Discount', value: discountLabel!),
        if (hasValidTrial)
          _PricingRow(
            label: 'Trial',
            value: trialType == 'views'
                ? '$trialValue lessons'
                : '$trialValue days',
          ),
      ],
    );
  }
}

class _PricingRow extends StatelessWidget {
  final String label;
  final String value;

  const _PricingRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87)),
        ],
      ),
    );
  }
}

class _WhatsAppBanner extends StatelessWidget {
  final String link;

  const _WhatsAppBanner({required this.link});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final uri = Uri.tryParse(link);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF25D366).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.chat_bubble_outline,
                color: Color(0xFF25D366), size: 22),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Join WhatsApp Group',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF128C7E),
                    ),
                  ),
                  Text(
                    'Connect with other learners',
                    style: TextStyle(fontSize: 12, color: Color(0xFF128C7E)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 14, color: Color(0xFF128C7E)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sticky bottom bar
// ---------------------------------------------------------------------------

class _StickyBottomBar extends StatelessWidget {
  final CohortModel cohort;
  final bool isFree;
  final bool hasValidTrial;
  final bool isEnrollmentClosed;
  final bool showDualButtons;
  final bool paymentsDisabled;
  final String displayCost;
  final EnrollmentProvider enrollmentProvider;
  final VoidCallback onFreeEnroll;
  final VoidCallback onTrialEnroll;
  final VoidCallback onPaidEnroll;
  final VoidCallback onContinue;

  const _StickyBottomBar({
    required this.cohort,
    required this.isFree,
    required this.hasValidTrial,
    required this.isEnrollmentClosed,
    required this.showDualButtons,
    required this.paymentsDisabled,
    required this.displayCost,
    required this.enrollmentProvider,
    required this.onFreeEnroll,
    required this.onTrialEnroll,
    required this.onPaidEnroll,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).padding.bottom + 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: _buildButtons(context),
    );
  }

  Widget _buildButtons(BuildContext context) {
    final isLoading = enrollmentProvider.isLoading;

    // Already enrolled
    if (cohort.hasEnrolled) {
      return _ActionButton(
        label: 'Continue Learning',
        onPressed: onContinue,
        isLoading: false,
        isPrimary: true,
      );
    }

    // Enrollment closed
    if (isEnrollmentClosed) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            disabledBackgroundColor: Colors.grey.shade200,
            disabledForegroundColor: Colors.grey.shade600,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          child: const Text(
            'Enrollment Closed',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    if (!isFree && paymentsDisabled) {
      if (hasValidTrial) {
        return _ActionButton(
          label: 'Start Free Trial',
          onPressed: isLoading ? null : onTrialEnroll,
          isLoading: isLoading,
          isPrimary: true,
        );
      }

      return SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            disabledBackgroundColor: const Color(0xFFFFF7ED),
            disabledForegroundColor: const Color(0xFFB45309),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          child: const Text(
            CoursePaymentAvailability.unavailableTitle,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    // Dual: Trial + Pay Now
    if (showDualButtons) {
      return Row(
        children: [
          Expanded(
            child: _ActionButton(
              label: 'Free Trial',
              onPressed: isLoading ? null : onTrialEnroll,
              isLoading: isLoading,
              isPrimary: false,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              label: 'Pay Now',
              onPressed: isLoading ? null : onPaidEnroll,
              isLoading: isLoading,
              isPrimary: true,
            ),
          ),
        ],
      );
    }

    // Single button
    String label;
    VoidCallback? action;
    if (isFree) {
      label = 'Enroll Now — Free';
      action = isLoading ? null : onFreeEnroll;
    } else if (hasValidTrial) {
      label = 'Start Free Trial';
      action = isLoading ? null : onTrialEnroll;
    } else {
      label = 'Enroll Now  ($displayCost)';
      action = isLoading ? null : onPaidEnroll;
    }

    return _ActionButton(
      label: label,
      onPressed: action,
      isLoading: isLoading,
      isPrimary: true,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isPrimary;

  const _ActionButton({
    required this.label,
    required this.onPressed,
    required this.isLoading,
    required this.isPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final content = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child:
                CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isPrimary ? Colors.white : const Color(0xFFFFA500),
            ),
          );

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: isPrimary
          ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFA500),
                disabledBackgroundColor: Colors.grey.shade200,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: content,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFFA500), width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: content,
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Media player (video or image)
// ---------------------------------------------------------------------------

class _CourseMediaPlayer extends StatefulWidget {
  final String? videoUrl;
  final String imageUrl;

  const _CourseMediaPlayer({required this.videoUrl, required this.imageUrl});

  @override
  State<_CourseMediaPlayer> createState() => _CourseMediaPlayerState();
}

class _CourseMediaPlayerState extends State<_CourseMediaPlayer> {
  YoutubePlayerController? _youtubeController;
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  String? _lastInitializedUrl;
  bool _isYoutubeVideo = false;
  bool _isVideoInitialized = false;
  bool _isInitializing = false;
  String? _videoError;

  @override
  void initState() {
    super.initState();
    _initializeVideo(widget.videoUrl);
  }

  @override
  void didUpdateWidget(covariant _CourseMediaPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _initializeVideo(widget.videoUrl);
    }
  }

  Future<void> _initializeVideo(String? url) async {
    final raw = url?.trim();
    if (raw == null || raw.isEmpty) {
      await _disposeControllers();
      if (mounted) {
        setState(() {
          _lastInitializedUrl = null;
          _isYoutubeVideo = false;
          _isVideoInitialized = true;
          _isInitializing = false;
          _videoError = null;
        });
      }
      return;
    }

    if (_lastInitializedUrl == raw) return;

    if (mounted) setState(() => _isInitializing = true);
    await _disposeControllers();

    try {
      final sanitized = raw.replaceAll(r'\/', '/').trim();
      if (_isYouTubeUrl(sanitized)) {
        await _initYouTube(sanitized);
      } else {
        await _initDirect(sanitized);
      }
      _lastInitializedUrl = raw;
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
          _isYoutubeVideo = false;
          _videoError = 'Failed to load video';
        });
      }
    } finally {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  Future<void> _initYouTube(String url) async {
    final videoId = _extractYouTubeId(url);
    if (videoId == null || videoId.length != 11) {
      throw Exception('Invalid YouTube ID');
    }
    final controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
        enableCaption: true,
        controlsVisibleAtStart: true,
      ),
    );
    if (mounted) {
      setState(() {
        _youtubeController = controller;
        _isYoutubeVideo = true;
        _isVideoInitialized = true;
        _videoError = null;
      });
    }
  }

  Future<void> _initDirect(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    await controller.initialize();
    final chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: false,
      looping: false,
      aspectRatio: 16 / 9,
      allowFullScreen: true,
    );
    if (mounted) {
      setState(() {
        _videoController = controller;
        _chewieController = chewieController;
        _isYoutubeVideo = false;
        _isVideoInitialized = true;
        _videoError = null;
      });
    } else {
      chewieController.dispose();
      await controller.dispose();
    }
  }

  bool _isYouTubeUrl(String url) {
    final s = url.toLowerCase();
    return s.contains('youtube.com') ||
        s.contains('youtu.be') ||
        s.contains('m.youtube.com');
  }

  String? _extractYouTubeId(String url) {
    final sanitized = url.replaceAll(r'\/', '/').trim();
    final converted = YoutubePlayer.convertUrlToId(sanitized);
    if (converted != null && converted.isNotEmpty) return converted;
    final uri = Uri.tryParse(sanitized);
    if (uri == null) return null;
    if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.last : null;
    }
    if (uri.host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      final idx = uri.pathSegments
          .indexWhere((s) => s == 'shorts' || s == 'embed' || s == 'live');
      if (idx != -1 && uri.pathSegments.length > idx + 1) {
        return uri.pathSegments[idx + 1];
      }
    }
    return null;
  }

  Future<void> _disposeControllers() async {
    final yc = _youtubeController;
    final vc = _videoController;
    final cc = _chewieController;
    _youtubeController = null;
    _videoController = null;
    _chewieController = null;
    yc?.dispose();
    cc?.dispose();
    await vc?.dispose();
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return Container(
        color: Colors.black,
        child: const Center(
            child: CircularProgressIndicator(color: Color(0xFFFFA500))),
      );
    }

    if (_videoError != null) {
      return _ImageFallback(imageUrl: widget.imageUrl);
    }

    if (_isYoutubeVideo && _youtubeController != null) {
      return YoutubePlayerBuilder(
        key: ValueKey(_youtubeController!.initialVideoId),
        player: YoutubePlayer(
          controller: _youtubeController!,
          showVideoProgressIndicator: true,
          progressIndicatorColor: const Color(0xFFFFA500),
        ),
        builder: (_, player) => player,
      );
    }

    if (!_isYoutubeVideo && _chewieController != null && _isVideoInitialized) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Chewie(controller: _chewieController!),
      );
    }

    return _ImageFallback(imageUrl: widget.imageUrl);
  }
}

class _ImageFallback extends StatelessWidget {
  final String imageUrl;

  const _ImageFallback({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        color: Colors.grey.shade200,
        child: const Center(
            child: Icon(Icons.image, size: 48, color: Colors.grey)),
      );
    }
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, __) => Container(
        color: Colors.grey.shade200,
        child: const Center(
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFFFA500))),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey.shade200,
        child: const Center(
            child:
                Icon(Icons.image_not_supported, size: 40, color: Colors.grey)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

String _formatDate(String raw) {
  if (raw.isEmpty) return 'TBD';
  try {
    return DateFormat('d MMM yyyy').format(DateTime.parse(raw).toLocal());
  } catch (_) {
    return raw;
  }
}

String _formatShortDate(DateTime dt) => DateFormat('d MMM yyyy').format(dt);

DateTime? _parseDateTime(String? raw) {
  final v = _normalizeOptionalValue(raw);
  if (v == null) return null;
  try {
    return DateTime.parse(v).toLocal();
  } catch (_) {
    return null;
  }
}

String? _normalizeOptionalValue(String? raw) {
  if (raw == null) return null;
  final v = raw.trim();
  if (v.isEmpty || v.toLowerCase() == 'null') return null;
  return v;
}

bool _isSelfPaced(String raw) {
  final n = raw.trim().toLowerCase().replaceAll('_', '');
  return n == 'selfpaced';
}

String _formatLearningType(String raw) {
  final n = _normalizeOptionalValue(raw) ?? 'Not specified';
  if (n.toLowerCase() == 'selfpaced') return 'Self-paced';
  if (n.toLowerCase() == 'instructor_led') return 'Instructor-led';
  return n
      .split('_')
      .where((p) => p.isNotEmpty)
      .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
      .join(' ');
}

String _capitalize(String raw) {
  if (raw.isEmpty) return raw;
  return raw[0].toUpperCase() + raw.substring(1).toLowerCase();
}

String? _formatDiscount(String? raw) {
  final n = _normalizeOptionalValue(raw);
  if (n == null || n == '0' || n == '0.0') return null;
  if (n.contains('%') || n.contains('₦') || n.toLowerCase().contains('off')) {
    return n;
  }
  return '$n%';
}

String _formatCostDisplay(String raw) {
  const naira = '₦';
  const l1 = 'â‚¦';
  const l2 = 'ƒ,İ';
  final cleaned = raw.replaceAll(l1, naira).replaceAll(l2, naira).trim();
  if (cleaned.isEmpty) return '';
  if (cleaned.contains(naira)) return cleaned;
  return naira + cleaned;
}

String? _applyDiscount(String costRaw, String? discountRaw) {
  final d = _normalizeOptionalValue(discountRaw);
  if (d == null) return null;
  final discountNum =
      double.tryParse(d.replaceAll('%', '').replaceAll('off', '').trim());
  if (discountNum == null || discountNum <= 0) return null;
  const naira = '₦';
  const l1 = 'â‚¦';
  const l2 = 'ƒ,İ';
  final costStr = costRaw
      .replaceAll(l1, '')
      .replaceAll(l2, '')
      .replaceAll(naira, '')
      .replaceAll(',', '')
      .trim();
  final cost = double.tryParse(costStr);
  if (cost == null || cost <= 0) return null;
  final discounted = cost * (1 - discountNum / 100);
  final formatted = NumberFormat('#,##0', 'en_NG').format(discounted.round());
  return '$naira$formatted';
}

// ---------------------------------------------------------------------------
// Enrollment payment WebView
// ---------------------------------------------------------------------------

class EnrollmentPaymentWebViewScreen extends StatefulWidget {
  final String paymentUrl;

  const EnrollmentPaymentWebViewScreen({super.key, required this.paymentUrl});

  @override
  State<EnrollmentPaymentWebViewScreen> createState() =>
      _EnrollmentPaymentWebViewScreenState();
}

class _EnrollmentPaymentWebViewScreenState
    extends State<EnrollmentPaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _hasClosed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onUrlChange: (change) {
          if (change.url != null && _isCallback(change.url!)) _close();
        },
        onNavigationRequest: (request) {
          if (_isCallback(request.url)) {
            _close();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  bool _isCallback(String url) {
    final u = url.toLowerCase();
    return u.startsWith('https://linkskool.com') ||
        u.startsWith('http://linkskool.com') ||
        u.startsWith('https://www.linkskool.com') ||
        u.startsWith('http://www.linkskool.com');
  }

  void _close() {
    if (_hasClosed || !mounted) return;
    _hasClosed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => _close(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFFFFA500),
          title: const Text(
            'Complete Payment',
            style: TextStyle(color: Colors.white),
          ),
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: _close,
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
