import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

class CourseImageSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const CourseImageSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final skeleton = Skeleton.leaf(
      enabled: true,
      child: Container(
        width: width,
        height: height,
        color: Colors.grey.shade300,
      ),
    );

    if (borderRadius == null) return skeleton;

    return ClipRRect(
      borderRadius: borderRadius!,
      child: skeleton,
    );
  }
}

class CourseImageError extends StatelessWidget {
  final double iconSize;

  const CourseImageError({
    super.key,
    this.iconSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported,
        size: iconSize,
        color: Colors.grey.shade500,
      ),
    );
  }
}
