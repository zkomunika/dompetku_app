import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  // Cek sesi tersimpan saat app dibuka
  Future<void> checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('currentUser');
    final token = prefs.getString('accessToken');
    if (userStr != null && token != null) {
      _user = User.fromJson(jsonDecode(userStr));
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await ApiService.login(email, password);
      if (data['success'] == true) {
        _user = User.fromJson(data['data']['user']);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = data['message'];
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Tidak dapat terhubung ke server.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    await ApiService.logout();
    _user = null;
    _isLoading = false;
    notifyListeners();
  }
}