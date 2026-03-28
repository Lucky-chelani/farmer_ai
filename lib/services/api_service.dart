import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://farmer-projects-kko9.onrender.com';

  /// POST /get-advice
  /// Fields: question, latitude, longitude, land_size, irrigation_type, months_to_harvest, crop_to_plant
  Future<Map<String, dynamic>> getAdvice({
    required double latitude,
    required double longitude,
    required double landSize,
    required String irrigationType,
    required int monthsToHarvest,
    required String cropToPlant,
    required String question,
  }) async {
    final url = Uri.parse('$baseUrl/get-advice');

    final body = jsonEncode({
      'question': question,
      'latitude': latitude,
      'longitude': longitude,
      'land_size': landSize,
      'irrigation_type': irrigationType.toLowerCase(),
      'months_to_harvest': monthsToHarvest,
      'crop_to_plant': cropToPlant.toLowerCase(),
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Server error ${response.statusCode}: ${response.body}',
        );
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: $e');
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  /// POST /approve-plan
  /// Fields: farmer_id, planner (list of {step, month})
  Future<Map<String, dynamic>> approvePlan({
    required String farmerId,
    required List<dynamic> planner,
  }) async {
    final url = Uri.parse('$baseUrl/approve-plan');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'farmer_id': farmerId,
          'planner': planner,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Approval failed ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error confirming plan: $e');
    }
  }

  /// GET /health
  Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
