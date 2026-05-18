import 'package:flutter/material.dart';

class CoursePaymentAvailability {
  static const bool paymentsEnabled = false;
  static const String unavailableTitle = 'Enrollment Temporarily Unavailable';
  static const String unavailableMessage =
      'Paid course enrollment is temporarily unavailable. You can still view course details or reserve a seat where available.';

  static bool get paymentsDisabled => !paymentsEnabled;

  static void showUnavailableMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(unavailableMessage),
        backgroundColor: Color(0xFFF59E0B),
      ),
    );
  }
}
