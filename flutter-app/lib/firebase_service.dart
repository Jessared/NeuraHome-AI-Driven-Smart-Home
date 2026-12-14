import 'dart:convert';
import 'package:http/http.dart' as http;

class FirebaseService {
  // Generic GET request
  Future<dynamic> getData(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('GET failed with status: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('GET error: $e');
      return null;
    }
  }

  // Generic PUT request (replaces entire data at the node)
  Future<bool> putData(String url, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse(url),
        body: jsonEncode(data),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('PUT error: $e');
      return false;
    }
  }

  // Generic PATCH request (updates specific fields)
  Future<bool> patchData(String url, Map<String, dynamic> data) async {
    try {
      final response = await http.patch(
        Uri.parse(url),
        body: jsonEncode(data),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('PATCH error: $e');
      return false;
    }
  }

  // Generic POST request (adds new child nodes)
  Future<bool> postData(String url, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        body: jsonEncode(data),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('POST error: $e');
      return false;
    }
  }
}
