import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/constants.dart';
import '../../model/explore/courses/course_model.dart';
import '../../model/explore/courses/program_courses_model.dart';
import 'package:linkschool/modules/explore/providers/cbt_user_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/course_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/enrollment_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/program_courses_provider.dart';
import '../cbt/widgets/cbt_auth_dialog.dart';
import 'course_content_screen.dart';
import 'course_details_screen.dart';
import 'course_payment_availability.dart';
import 'widgets/course_image_placeholder.dart';
import 'course_selection_screen.dart';
import 'course_waiting_screen.dart';

class ExploreCoursesSeeAllScreen extends StatefulWidget {
  final String categoryName;
  final Color categoryColor;
  final String? categorySlug;
  final int? profileId;
  final int categoryId;

  const ExploreCoursesSeeAllScreen({
    super.key,
    required this.categoryName,
    required this.categoryColor,
    required this.categoryId,
    this.categorySlug,
    this.profileId,
  });

  @override
  State<ExploreCoursesSeeAllScreen> createState() =>
      _ExploreCoursesSeeAllScreenState();
}

class _ExploreCoursesSeeAllScreenState
    extends State<ExploreCoursesSeeAllScreen> {
  int? _profileId;
  String? _email;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_resolvePaymentContext());
      unawaited(_fetchCourses());
    });
  }

  Future<void> _resolvePaymentContext() async {
    if (_profileId != null && _email != null) return;
    if (!mounted) return;
    final user = context.read<CbtUserProvider>().currentUser;
    if (user == null) return;
    _email = user.email;
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getInt('active_profile_id');
    _profileId =
        savedId ?? (user.profiles.isNotEmpty ? user.profiles.first.id : null);
  }

  Future<void> _handleSignIn() async {
    if (!mounted) return;
    final signedIn = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const CbtAuthDialog(),
    );
    if (signedIn != true || !mounted) return;

    final cbtUserProvider = context.read<CbtUserProvider>();
    await cbtUserProvider.refreshCurrentUser(forceNetwork: true);

    // Clear so _resolvePaymentContext re-reads the freshly fetched user.
    _profileId = null;
    _email = null;
    await _resolvePaymentContext();
  }

  Future<void> _fetchCourses() async {
    final slug = widget.categorySlug?.trim() ?? '';
    if (slug.isEmpty) return;

    // Ensure context is resolved before checking profileId.
    await _resolvePaymentContext();
    if (!mounted) return;

    var profileId = widget.profileId ?? _profileId;
    if (profileId == null) {
      await _handleSignIn();
      if (!mounted) return;
      profileId = widget.profileId ?? _profileId;
      if (profileId == null) return; // user cancelled sign-in or has no profile
    }

    await context
        .read<ProgramCoursesProvider>()
        .fetchBySlug(slug, profileId: profileId);
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  Future<void> _openCourseSelection(String slug) async {
    final targetSlug = slug.trim();
    if (targetSlug.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Program slug is required to enroll.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseSelectionScreen(
          slug: targetSlug,
          returnToExploreCourses: true,
        ),
      ),
    );
    if (result == true && mounted) await _fetchCourses();
  }

  Future<void> _handleCourseTap(CourseModel course) async {
    if (!mounted) return;

    final nextAction = course.nextAction ?? 'description';
    switch (nextAction) {
      case 'content':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseContentScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );

      case 'waiting':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseWaitingScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );

      case 'payment':
        if (CoursePaymentAvailability.paymentsDisabled) {
          CoursePaymentAvailability.showUnavailableMessage(context);
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseDetailsScreen(
                cohortId: course.cohortId,
                slug: course.slug,
              ),
            ),
          );
          break;
        }
        await _handlePaymentAction(course);
        return; // overrideNextAction already called inside; skip refresh below

      case 'description':
      default:
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseDetailsScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );
    }

    // Refresh both the program list and the main explore list so nextAction
    // is up to date when the user returns to either screen.
    if (mounted) {
      unawaited(_fetchCourses());
      context.read<ExploreCourseProvider>().silentRefresh(
            profileId: widget.profileId ?? _profileId,
          );
    }
  }

  // ---------------------------------------------------------------------------
  // Payment
  // ---------------------------------------------------------------------------

  Future<void> _handlePaymentAction(CourseModel course) async {
    if (CoursePaymentAvailability.paymentsDisabled) {
      CoursePaymentAvailability.showUnavailableMessage(context);
      return;
    }

    await _resolvePaymentContext();
    if (!mounted) return;

    final enrollmentProvider = context.read<EnrollmentProvider>();
    try {
      final paymentResponse = await enrollmentProvider.initiateMobilePayment({
        'profile_id': _profileId,
        'cohort_id': course.cohortId,
        'course_id': course.id,
        'email': _email,
        'program_id': course.programId,
      }, course.cohortId.toString());
      if (!mounted) return;

      final paymentData = paymentResponse['data'] as Map<String, dynamic>?;
      final paymentUrl = paymentData?['payment_url'] as String?;
      final reference = paymentData?['reference'] as String?;

      if (paymentUrl == null || reference == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to initialize payment.')));
        return;
      }

      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EnrollmentPaymentWebViewScreen(paymentUrl: paymentUrl),
      ));
      if (!mounted) return;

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

      // Immediately update both the program list and the main explore list.
      if (course.cohortId != null) {
        context
            .read<ProgramCoursesProvider>()
            .overrideNextAction(course.cohortId!, statusNextAction);
        context
            .read<ExploreCourseProvider>()
            .overrideNextAction(course.cohortId!, statusNextAction);
      }

      if (statusNextAction == 'waiting') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseWaitingScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseContentScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );
      }

      if (mounted) unawaited(_fetchCourses());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Payment failed: $e')));
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<ProgramCoursesProvider>(
      builder: (context, provider, _) {
        final displayCourses = provider.courses;
        final title = provider.program?.name.isNotEmpty == true
            ? provider.program!.name
            : widget.categoryName;

        if (provider.isLoading && displayCourses.isEmpty) {
          return Scaffold(
            appBar: Constants.customAppBar(
              context: context,
              showBackButton: true,
              title: title,
            ),
            backgroundColor: const Color(0xFFF7F8FC),
            body: const Center(
                child: CircularProgressIndicator(color: Color(0xFFFFA500))),
          );
        }

        if (displayCourses.isEmpty && provider.errorMessage.isNotEmpty) {
          return Scaffold(
            appBar: Constants.customAppBar(
              context: context,
              showBackButton: true,
              title: title,
            ),
            backgroundColor: const Color(0xFFF7F8FC),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      provider.errorMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _fetchCourses,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFA500),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF7F8FC),
          appBar: Constants.customAppBar(
            context: context,
            showBackButton: true,
            title: title,
          ),
          body: Column(
            children: [
              _buildHeroCard(provider.program),
              Expanded(
                child: displayCourses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 56,
                              color:
                                  widget.categoryColor.withValues(alpha: 0.6),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No courses available',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'This category does not have any courses yet.',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFFFFA500),
                        onRefresh: _fetchCourses,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          itemCount: displayCourses.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  '${displayCourses.length} Course${displayCourses.length == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              );
                            }
                            final course = displayCourses[index - 1];
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: index == displayCourses.length ? 0 : 12,
                              ),
                              child: _buildCourseCard(course),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Hero card
  // ---------------------------------------------------------------------------

  Widget _buildHeroCard(ProgramModel? program) {
    final shortName = (program?.shortname ?? '').trim();
    final name = (program?.name ?? widget.categoryName).trim();
    final heroTitle = name.isNotEmpty ? name : 'Programme';
    final targetSlug = (program?.slug ?? widget.categorySlug ?? '').trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF1F2937)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shortName.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFA500).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                shortName.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFFA500),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          Text(
            heroTitle,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (targetSlug.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _openCourseSelection(targetSlug),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFA500),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: const Text('Enroll Now'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Course card
  // ---------------------------------------------------------------------------

  Widget _buildCourseCard(CourseModel course) {
    final imageUrl = course.imageUrl.startsWith('https')
        ? course.imageUrl
        : 'https://linkskool.net/${course.imageUrl}';

    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _handleCourseTap(course),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 96,
                      height: 76,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return const CourseImageSkeleton(
                              width: 96, height: 76);
                        },
                        errorBuilder: (_, __, ___) =>
                            const CourseImageError(iconSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 60, top: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.courseName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                              height: 1.25,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            course.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: _statusBadge(course),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(CourseModel course) {
    final (label, color) = switch (course.nextAction ?? '') {
      'content' => ('Continue', const Color(0xFF059669)),
      'waiting' => ('Starting Soon', const Color(0xFF2563EB)),
      'payment' => ('Pay to Unlock', const Color(0xFFD97706)),
      'description' => ('Open', const Color(0xFF6B7280)),
      _ => course.isEnrolled
          ? ('Continue', const Color(0xFF059669))
          : ('Open', const Color(0xFF6B7280)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
