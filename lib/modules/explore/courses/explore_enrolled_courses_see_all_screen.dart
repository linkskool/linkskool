import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/constants.dart';
import '../../model/explore/courses/course_model.dart';
import 'package:linkschool/modules/explore/providers/cbt_user_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/course_provider.dart';
import 'package:linkschool/modules/explore/providers/courses/enrollment_provider.dart';
import 'course_content_screen.dart';
import 'course_details_screen.dart';
import 'course_payment_availability.dart';
import 'course_waiting_screen.dart';
import 'widgets/course_image_placeholder.dart';

class ExploreEnrolledCoursesSeeAllScreen extends StatefulWidget {
  final String categoryName;
  final Color categoryColor;
  final int? profileId;
  final List<CourseModel> courses;

  const ExploreEnrolledCoursesSeeAllScreen({
    super.key,
    required this.categoryName,
    required this.categoryColor,
    required this.courses,
    this.profileId,
  });

  @override
  State<ExploreEnrolledCoursesSeeAllScreen> createState() =>
      _ExploreEnrolledCoursesSeeAllScreenState();
}

class _ExploreEnrolledCoursesSeeAllScreenState
    extends State<ExploreEnrolledCoursesSeeAllScreen> {
  int? _profileId;
  String? _email;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _resolvePaymentContext());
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

  Future<void> _handleCourseTap(CourseModel course) async {
    if (!mounted) return;

    final nextAction = course.nextAction ?? 'content';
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
        return;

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

    if (mounted) {
      context.read<ExploreCourseProvider>().silentRefresh(
            profileId: widget.profileId ?? _profileId,
          );
    }
  }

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

      if (course.cohortId != null) {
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

      if (mounted) {
        context.read<ExploreCourseProvider>().silentRefresh(
              profileId: widget.profileId ?? _profileId,
            );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Payment failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildScaffold(
      context: context,
      title: '${widget.categoryName} Courses',
      courses: widget.courses,
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required String title,
    required List<CourseModel> courses,
  }) {
    return Scaffold(
      appBar: Constants.customAppBar(
        context: context,
        showBackButton: true,
        title: title,
      ),
      body: Container(
        decoration: Constants.customBoxDecoration(context),
        child: courses.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 56,
                      color: widget.categoryColor.withValues(alpha: 0.85),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No enrolled courses yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your enrolled courses will appear here.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  const SizedBox(height: 16),
                  ...courses.asMap().entries.map((entry) {
                    final index = entry.key;
                    final course = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index == courses.length - 1 ? 0 : 12,
                      ),
                      child: _buildCourseCard(
                        context: context,
                        course: course,
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }

  Widget _buildCourseCard({
    required BuildContext context,
    required CourseModel course,
  }) {
    final imageUrl = course.imageUrl.startsWith('https')
        ? course.imageUrl
        : 'https://linkskool.net/${course.imageUrl}';

    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _handleCourseTap(course),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const CourseImageSkeleton();
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const CourseImageError(iconSize: 36);
                    },
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _badge(
                    course.isEnrolled ? 'Enrolled' : 'Open',
                    course.isEnrolled
                        ? Colors.green.shade700
                        : Colors.orange.shade700,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.courseName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    course.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _infoChip(course.priceLabel, Colors.black87),
                      if (course.hasTrial)
                        _infoChip(course.trialLabel, Colors.orange),
                      if (course.lessonsTaken != null)
                        _infoChip(
                          '${course.lessonsTaken} lessons taken',
                          Colors.blueGrey,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _infoChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
