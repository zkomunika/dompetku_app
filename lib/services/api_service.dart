import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/transaction.dart';

class ApiService {
  static const String baseUrl = 'https://fc57-114-122-69-25.ngrok-free.app/api';

  static const Map<String, String> _baseHeaders = {
    'Content-Type': 'application/json',
    'ngrok-skip-browser-warning': 'true',
  };

  // ── TOKEN MANAGEMENT ──
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('accessToken');
  }

  static Future<void> saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', access);
    await prefs.setString('refreshToken', refresh);
  }

  static Future<void> saveUser(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentUser', jsonEncode(userData));
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getAccessToken();
    return {
      ..._baseHeaders,
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── REFRESH TOKEN ──
  static Future<bool> refreshAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refreshToken');
    if (refreshToken == null) return false;

    final res = await http.post(
      Uri.parse('$baseUrl/auth/refresh'),
      headers: _baseHeaders,
      body: jsonEncode({'refreshToken': refreshToken}),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      await prefs.setString('accessToken', data['data']['accessToken']);
      return true;
    }
    return false;
  }

  // ── AUTH ──
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: _baseHeaders,
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 && data['success']) {
      await saveTokens(data['data']['accessToken'], data['data']['refreshToken']);
      await saveUser(data['data']['user']);
    }
    return data;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refreshToken');
    final headers = await _authHeaders();
    try {
      await http.post(
        Uri.parse('$baseUrl/auth/logout'),
        headers: headers,
        body: jsonEncode({'refreshToken': refreshToken}),
      );
    } catch (_) {}
    await clearAll();
  }

  // ── TRANSACTIONS ──
  static Future<Map<String, dynamic>> getTransactions({
    String? type, String? startDate, String? endDate,
  }) async {
    String url = '$baseUrl/transactions?limit=50';
    if (type != null && type.isNotEmpty) url += '&type=$type';
    if (startDate != null && startDate.isNotEmpty) url += '&start_date=$startDate';
    if (endDate != null && endDate.isNotEmpty) url += '&end_date=$endDate';

    var headers = await _authHeaders();
    var res = await http.get(Uri.parse(url), headers: headers);

    // Auto refresh jika 401
    if (res.statusCode == 401) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        headers = await _authHeaders();
        res = await http.get(Uri.parse(url), headers: headers);
      }
    }

    final data = jsonDecode(res.body);
    if (data['success'] == true) {
      final List txList = data['data'];
      return {
        'success': true,
        'data': txList.map((e) => Transaction.fromJson(e)).toList(),
        'summary': data['summary'],
      };
    }
    return {'success': false, 'message': data['message']};
  }

  static Future<Map<String, dynamic>> addTransaction(Map<String, dynamic> body) async {
    final headers = await _authHeaders();
    final res = await http.post(
      Uri.parse('$baseUrl/transactions'),
      headers: headers,
      body: jsonEncode(body),
    );
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> updateTransaction(int id, Map<String, dynamic> body) async {
    final headers = await _authHeaders();
    final res = await http.put(
      Uri.parse('$baseUrl/transactions/$id'),
      headers: headers,
      body: jsonEncode(body),
    );
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> deleteTransaction(int id) async {
    final headers = await _authHeaders();
    final res = await http.delete(
      Uri.parse('$baseUrl/transactions/$id'),
      headers: headers,
    );
    return jsonDecode(res.body);
  }
}