import 'package:flutter/material.dart';

const String coursePaymentUnavailableMessage =
    'Course payment will be available soon.';

void showCoursePaymentUnavailable(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(coursePaymentUnavailableMessage),
      backgroundColor: Colors.orange,
    ),
  );
}
