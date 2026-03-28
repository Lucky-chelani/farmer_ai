import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://farmer-projects-kko9.onrender.com';

  Future<Map<String, dynamic>> getAdvice({
    required double latitude,
    required double longitude,
    required String city,
    required double landSize,
    required String irrigationType,
    required int monthsToHarvest,
    required String cropToPlant,
    required String question,
  }) async {
    final url = Uri.parse('$baseUrl/get-advice');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'question': question,
          'latitude': latitude,
          'longitude': longitude,
          'city': 'Bhopal',
          'land_size': landSize,
          'irrigation_type': irrigationType,
          'months_to_harvest': monthsToHarvest,
          'crop_to_plant': cropToPlant,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to load advice (status ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error connecting to backend: $e');
    }
  }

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
          'Failed to approve plan (status ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error confirming plan: $e');
    }
  }
}
