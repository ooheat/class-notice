import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthApiService {
  static const String _defaultBaseUrl =
      'https://class-notice-api-h7emeegnhsc0b8dx.eastasia-01.azurewebsites.net/api';

  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'auth_user_id';
  static const String _displayNameKey = 'auth_display_name';
  static const String _emailKey = 'auth_email';
  static const String _joinedRoomInfoKey = 'joined_room_info';
  static const String _schoolInfoKey = 'school_info';

  final String baseUrl;

  AuthApiService({String? baseUrl})
    : baseUrl =
          (baseUrl ?? const String.fromEnvironment('API_BASE_URL')).isNotEmpty
          ? (baseUrl ?? const String.fromEnvironment('API_BASE_URL'))
          : _defaultBaseUrl;

  Future<Map<String, dynamic>> checkUserId(String userId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/check-userid'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': userId}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400) {
      return {
        'ok': false,
        'available': false,
        'message': body['message'] ?? '아이디 확인에 실패했어요.',
      };
    }

    return {
      'ok': true,
      'available': body['available'] == true,
      'message': body['message'] ?? '',
    };
  }

  Future<Map<String, dynamic>> signup({
    required String displayName,
    required String userId,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/signup'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'displayName': displayName,
        'userId': userId,
        'email': email,
        'password': password,
      }),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '회원가입에 실패했어요.'};
    }

    await _saveAuthData(body);
    return {'ok': true, 'message': body['message'] ?? '회원가입이 완료됐어요.'};
  }

  Future<Map<String, dynamic>> login({
    required String userId,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': userId, 'password': password}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '로그인에 실패했어요.'};
    }

    await _saveAuthData(body);
    return {'ok': true, 'message': body['message'] ?? '로그인 성공!'};
  }

  // 인증 코드 발송
  Future<Map<String, dynamic>> sendVerificationCode(String email) async {
    final response = await http.post(
      Uri.parse('$baseUrl/send-verification'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '인증코드 발송에 실패했어요.'};
    }

    return {'ok': true, 'message': body['message'] ?? '인증코드를 이메일로 전송했습니다.'};
  }

  // 인증 코드 검증 및 회원가입
  Future<Map<String, dynamic>> verifyCode({
    required String email,
    required String code,
    required String displayName,
    required String userId,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/verify-code'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'code': code,
        'displayName': displayName,
        'userId': userId,
        'password': password,
      }),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '인증에 실패했어요.'};
    }

    await _saveAuthData(body);
    return {'ok': true, 'message': body['message'] ?? '회원가입이 완료됐어요.'};
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_displayNameKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_joinedRoomInfoKey);
    await prefs.remove(_schoolInfoKey);
  }

  Future<Map<String, dynamic>> saveSchoolInfo(
    Map<String, dynamic> schoolInfo,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/users/school-info'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'schoolInfo': schoolInfo}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '학교 정보 저장에 실패했어요.'};
    }

    final saved = body['schoolInfo'] as Map<String, dynamic>? ?? schoolInfo;
    await prefs.setString(_schoolInfoKey, jsonEncode(saved));
    return {'ok': true, 'message': body['message'] ?? '학교 정보가 저장됐어요.'};
  }

  Future<void> _saveAuthData(Map<String, dynamic> body) async {
    final prefs = await SharedPreferences.getInstance();
    final token = body['token'] as String?;
    final user = body['user'] as Map<String, dynamic>?;
    final joinedRoom = body['joinedRoom'] as Map<String, dynamic>?;
    final schoolInfo = body['schoolInfo'] as Map<String, dynamic>?;

    if (token != null && token.isNotEmpty) {
      await prefs.setString(_tokenKey, token);
    }
    if (user != null) {
      final userId = user['userId'] as String?;
      final displayName = user['displayName'] as String?;
      final email = user['email'] as String?;

      if (userId != null) {
        await prefs.setString(_userIdKey, userId);
      }
      if (displayName != null) {
        await prefs.setString(_displayNameKey, displayName);
      }
      if (email != null) {
        await prefs.setString(_emailKey, email);
      }
    }

    if (joinedRoom != null) {
      await prefs.setString(_joinedRoomInfoKey, jsonEncode(joinedRoom));
    } else {
      await prefs.remove(_joinedRoomInfoKey);
    }

    if (schoolInfo != null) {
      await prefs.setString(_schoolInfoKey, jsonEncode(schoolInfo));
    }
  }

  Map<String, dynamic> _decodeJson(String source) {
    if (source.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(source) as Map<String, dynamic>;
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
