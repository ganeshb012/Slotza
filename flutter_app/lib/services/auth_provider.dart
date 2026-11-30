import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'api_service.dart';

class AuthProvider extends ChangeNotifier {
  SlotzaUser? _user;
  String? _token;
  String _language = 'en';
  bool _loading = true;
  bool _ttsEnabled = true;

  SlotzaUser? get user => _user;
  String? get token => _token;
  String get language => _language;
  bool get loading => _loading;
  bool get ttsEnabled => _ttsEnabled;
  bool get isAuthenticated => _user != null && _token != null;

  Future<void> initialize() async {
    await ApiService.init();
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('slotza_token');
    _language = prefs.getString('slotza_lang') ?? 'en';
    _ttsEnabled = prefs.getBool('slotza_tts') ?? true;

    final userStr = prefs.getString('slotza_user');
    if (userStr != null) {
      try {
        _user = SlotzaUser.fromJson(jsonDecode(userStr) as Map<String, dynamic>);
      } catch (_) {
        _user = null;
      }
    }

    if (_token != null && _user != null) {
      // Immediately keep the user signed in (like Uber) and refresh profile in background
      _loading = false;
      notifyListeners();
      _refreshProfileInBackground(prefs);
      return;
    }

    if (_token != null) {
      try {
        final me = await ApiService.get('/api/auth/me') as Map<String, dynamic>;
        _user = SlotzaUser.fromJson(me);
        await prefs.setString('slotza_user', jsonEncode(_user!.toJson()));
        _language = _user!.preferredLanguage;
        await prefs.setString('slotza_lang', _language);
      } on ApiException catch (e) {
        if (e.statusCode == 401) {
          await logout();
        }
      } catch (_) {
        // Keep token on network/offline errors
      }
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> _refreshProfileInBackground(SharedPreferences prefs) async {
    try {
      final me = await ApiService.get('/api/auth/me') as Map<String, dynamic>;
      _user = SlotzaUser.fromJson(me);
      await prefs.setString('slotza_user', jsonEncode(_user!.toJson()));
      _language = _user!.preferredLanguage;
      await prefs.setString('slotza_lang', _language);
      notifyListeners();
    } on ApiException catch (e) {
      // Only force re-login if the token is genuinely rejected (401)
      if (e.statusCode == 401) {
        await logout();
      }
    } catch (_) {
      // Network/timeout/offline: keep the user logged in!
    }
  }

  Future<void> _saveAuth(Map<String, dynamic> authResp) async {
    final prefs = await SharedPreferences.getInstance();
    _token = authResp['access_token'] as String;
    _user = SlotzaUser.fromJson(authResp['user'] as Map<String, dynamic>);
    await ApiService.setToken(_token);
    await prefs.setString('slotza_user', jsonEncode(_user!.toJson()));
    _language = _user!.preferredLanguage;
    await prefs.setString('slotza_lang', _language);
    notifyListeners();
  }

  Future<Map<String, dynamic>> sendOtp(String phone) async {
    final res = await ApiService.post('/api/auth/otp/send', body: {'phone': phone});
    return Map<String, dynamic>.from(res as Map);
  }

  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/otp/verify', body: {'phone': phone, 'otp': otp}) as Map,
    );
    if (res['requires_registration'] == false && res['access_token'] != null) {
      await _saveAuth(res);
    }
    return res;
  }

  Future<SlotzaUser> completeOtpRegistration(Map<String, dynamic> payload) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/otp/complete', body: payload) as Map,
    );
    await _saveAuth(res);
    return _user!;
  }

  Future<Map<String, dynamic>> googleSignIn(Map<String, dynamic> payload) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/google', body: payload) as Map,
    );
    if (res['requires_registration'] == false && res['access_token'] != null) {
      await _saveAuth(res);
    }
    return res;
  }

  Future<SlotzaUser> completeGoogleRegistration(Map<String, dynamic> payload) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/google/complete', body: payload) as Map,
    );
    await _saveAuth(res);
    return _user!;
  }

  Future<SlotzaUser> login(String email, String password) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/login', body: {'email': email, 'password': password}) as Map,
    );
    await _saveAuth(res);
    return _user!;
  }

  Future<SlotzaUser> register(Map<String, dynamic> payload) async {
    final res = Map<String, dynamic>.from(
      await ApiService.post('/api/auth/register', body: payload) as Map,
    );
    await _saveAuth(res);
    return _user!;
  }

  Future<SlotzaUser> updateProfile(Map<String, dynamic> payload) async {
    final res = Map<String, dynamic>.from(
      await ApiService.patch('/api/auth/me', body: payload) as Map,
    );
    await _saveAuth(res);
    return _user!;
  }

  Future<void> changeLanguage(String lang) async {
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('slotza_lang', lang);
    notifyListeners();
    if (_token != null) {
      try {
        await updateProfile({'preferred_language': lang});
      } catch (_) {}
    }
  }

  Future<void> setTtsEnabled(bool enabled) async {
    _ttsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('slotza_tts', enabled);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    await ApiService.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('slotza_user');
    notifyListeners();
  }
}
