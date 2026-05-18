import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';

import '../course_payment_availability.dart';
import 'course_image_placeholder.dart';

class ExploreCourseCard extends StatelessWidget {
  final CourseModel course;
  final CategoryModel category;
  final bool isPressed;
  final bool isLoading;
  final CacheManager cacheManager;
  final VoidCallback onTap;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;

  const ExploreCourseCard({
    super.key,
    required this.course,
    required this.category,
    required this.isPressed,
    required this.isLoading,
    required this.cacheManager,
    required this.onTap,
    required this.onTapDown,
    required this.onTapCancel,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Material(
          color: Colors.white,
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onTapDown: (_) => onTapDown(),
            onTapCancel: onTapCancel,
            onTapUp: (_) => onTapCancel(),
            borderRadius: BorderRadius.circular(12),
            splashColor: const Color(0xFFFFA500).withValues(alpha: 0.16),
            highlightColor: const Color(0xFFFFA500).withValues(alpha: 0.08),
            child: AnimatedScale(
              scale: isPressed ? 0.985 : 1.0,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CourseImage(course: course, cacheManager: cacheManager),
                      Expanded(
                          child:
                              _CourseInfo(course: course, category: category)),
                    ],
                  ),
                  if (isLoading) _LoadingOverlay(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseImage extends StatelessWidget {
  final CourseModel course;
  final CacheManager cacheManager;

  const _CourseImage({required this.course, required this.cacheManager});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: Stack(
        children: [
          CachedNetworkImage(
            cacheManager: cacheManager,
            imageUrl: course.imageUrl,
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (_, __) => const CourseImageSkeleton(height: 120),
            errorWidget: (_, __, ___) => const CourseImageError(),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: _PriceBadge(
              isFree: course.isFree,
              label: course.priceLabel,
              paymentsDisabled: CoursePaymentAvailability.paymentsDisabled,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceBadge extends StatelessWidget {
  final bool isFree;
  final String label;
  final bool paymentsDisabled;

  const _PriceBadge({
    required this.isFree,
    required this.label,
    required this.paymentsDisabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isFree
            ? Colors.green.shade600
            : paymentsDisabled
                ? const Color(0xFFF59E0B)
                : Colors.red.shade600,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isFree
            ? 'Free'
            : paymentsDisabled
                ? 'Paused'
                : label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _CourseInfo extends StatelessWidget {
  final CourseModel course;
  final CategoryModel category;

  const _CourseInfo({required this.course, required this.category});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course.courseName,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              course.description,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade600, height: 1.3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          _ProviderRow(programName: category.name),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _ProviderRow extends StatelessWidget {
  final String programName;

  const _ProviderRow({required this.programName});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFA500), Color(0xFFFF6B00)],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: Text(
              'B',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                programName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Powered By Digital Dreams',
                style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.white.withValues(alpha: 0.55),
          child: const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFA500)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
