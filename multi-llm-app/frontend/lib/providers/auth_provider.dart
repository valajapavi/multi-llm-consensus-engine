import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String? get error => _error;

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await ApiService.login(email, password);
      if (data.containsKey('access_token')) {
        await ApiService.setToken(data['access_token']);
        _user = data['user'];
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = data['detail'] ?? 'Login failed';
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> signup(String email, String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await ApiService.signup(email, username, password);
      if (data.containsKey('access_token')) {
        await ApiService.setToken(data['access_token']);
        _user = data['user'];
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = data['detail'] ?? 'Signup failed';
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await ApiService.logout();
    _user = null;
    notifyListeners();
  }

  Future<bool> loadUser() async {
    try {
      final token = await ApiService.getToken();
      if (token == null) return false;
      final data = await ApiService.getMe();
      if (data.containsKey('id')) {
        _user = data;
        notifyListeners();
        return true;
      }
    } catch (e) {
      // token expired or invalid
    }
    return false;
  }

  Future<void> updateProfile(String? email, String? username) async {
    final data = <String, dynamic>{};
    if (email != null) data['email'] = email;
    if (username != null) data['username'] = username;
    final result = await ApiService.updateMe(data);
    if (result.containsKey('user')) {
      _user = {...?_user, ...result['user']};
      notifyListeners();
    }
  }

  Future<bool> changePassword(String oldPass, String newPass) async {
    try {
      final result = await ApiService.changePassword(oldPass, newPass);
      return result.containsKey('message');
    } catch (e) {
      return false;
    }
  }
}
