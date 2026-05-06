import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:linkschool/config/env_config.dart';

class EnrollmentService {
  final String baseUrl = "https://linkskool.net/api/v3/public";

  String _message(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map) {
        final msg = decoded['message'];
        if (msg is String && msg.isNotEmpty) return msg;
      }
    } catch (_) {}
    return 'Something went wrong.';
  }

  Future<Map<String, dynamic>> enrollmentService(
      Map<String, dynamic> enrollmentData,
  
      String cohortId,
  ) async {
    // Implementation for creating user profile
     try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }
      // learning/cohorts/2/enrollments
      final url = "$baseUrl/learning/cohorts/$cohortId/enrollments";

      final payload = enrollmentData.map((key, value) => MapEntry(key, value.toString()));
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
        body: payload,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_message(response.body));

      } else {
      }

      final decoded = json.decode(response.body);
      return decoded;
    } catch (e) {
        throw Exception("Error enrolling user: $e");
      }
  }


  // payment service

  Future<Map<String, dynamic>> enrollmentPayment(
      Map<String, dynamic> paymentData,
  
      String cohortId,
  ) async {
    // Implementation for creating user profile
     try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }
      // learning/cohorts/2/enrollments
      final url = "$baseUrl/learning/cohorts/$cohortId/enrollments/payment";

      final payload = paymentData.map((key, value) => MapEntry(key, value.toString()));
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
        body: payload,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_message(response.body));

      } else {
      }

      final decoded = json.decode(response.body);
      return decoded;
    } catch (e) {
        throw Exception("Error processing payment: $e");
      }
  }


  Future<Map<String, dynamic>> initiateMobilePayment(
      Map<String, dynamic> paymentData, String cohortId) async {
    try {
      final apiKey = EnvConfig.apiKey;
      if (apiKey.isEmpty) throw Exception("API KEY not found");

      final url =
          "$baseUrl/learning/cohorts/$cohortId/enrollments/mobile-payment";
      final payload =
          paymentData.map((key, value) => MapEntry(key, value.toString()));
      final response = await http.post(
        Uri.parse(url),
        headers: {"Accept": "application/json", "X-API-KEY": apiKey},
        body: payload,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_message(response.body));
      }

      return json.decode(response.body);
    } catch (e) {
      throw Exception("Error initiating mobile payment: $e");
    }
  }

  Future<Map<String, dynamic>> checkCheckoutStatus(String reference) async {
    try {
      final apiKey = EnvConfig.apiKey;
      if (apiKey.isEmpty) throw Exception("API KEY not found");

      final url =
          "$baseUrl/learning/cohorts/enrollments/checkout/$reference/status";
      final response = await http.get(
        Uri.parse(url),
        headers: {"Accept": "application/json", "X-API-KEY": apiKey},
      );

      if (response.statusCode != 200) {
        throw Exception(_message(response.body));
      }

      return json.decode(response.body);
    } catch (e) {
      throw Exception("Error checking checkout status: $e");
    }
  }

  Future<bool> fetchPaymentStatus({
    required String cohortId,
    required int profileId,
  }) async {
    try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }

      final uri = Uri.parse(
        "$baseUrl/learning/cohorts/$cohortId/enrollments/payment-status",
      ).replace(queryParameters: {
        "profile_id": profileId.toString(),
      });

      final response = await http.get(
        uri,
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
      );

      if (response.statusCode != 200) {
        throw Exception(_message(response.body));
      }

      final decoded = json.decode(response.body);
      final data = decoded['data'] as Map<String, dynamic>?;
      final statusValue = data?['payment_status'];
      if (statusValue is bool) {
        return statusValue;
      }
      if (statusValue is num) {
        return statusValue == 1;
      }
      if (statusValue is String) {
        final normalized = statusValue.toLowerCase();
        return normalized == 'paid' ||
            normalized == 'true' ||
            normalized == '1';
      }
      return false;
    } catch (e) {
      throw Exception("Error fetching payment status: $e");
    }
  }
  // updating view trials 
  Future<Map<String, dynamic>> updateTrialView(   Map<String, dynamic> trialData,   int cohortId,
  ) async {
    // Implementation for creating user profile
     try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }
      // learning/courses/2/trial-views
      final url = "$baseUrl/learning/courses/$cohortId/enrollments/lessons-taken";

      final payload = trialData.map((key, value) => MapEntry(key, value.toString()));
      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
        body: payload,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_message(response.body));

      } else {
      }

      final decoded = json.decode(response.body);
      return decoded;
    } catch (e) {
        throw Exception("Error updating trial view: $e");
      }
  }

 

}





