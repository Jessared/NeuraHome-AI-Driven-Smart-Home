import 'dart:convert';
import 'package:http/http.dart' as http;

class NeuraBotApiService {
 final String baseUrl = const String.fromEnvironment('NEURAHOME_NEURABOT_API_URL');  // ✅


  // === Get smart reply and command ===
  Future<Map<String, dynamic>> getNeuraReply(String message) async {
    final url = Uri.parse('$baseUrl/neura-reply');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'message': message}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      // ✅ Fix: Properly parse the nested smart_reply object
      return {
        'smart_reply': data['smart_reply']['reply'] ?? 'No reply.',
        'send_command': data['smart_reply']['send_command'],
      };
    } else {
      throw Exception('Failed to fetch NeuraBot reply');
    }
  }

  // === Get current fuzzy threshold ===
  Future<int> getThreshold() async {
    final url = Uri.parse('$baseUrl/get-threshold');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['threshold'] ?? 80;
    } else {
      throw Exception('Failed to fetch threshold');
    }
  }

  // === Update fuzzy threshold ===
  Future<bool> updateThreshold(int newThreshold) async {
    final url = Uri.parse('$baseUrl/update-threshold');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'threshold': newThreshold}),
    );

    return response.statusCode == 200;
  }
}
