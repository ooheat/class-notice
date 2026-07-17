import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RoomApiService {
  static const String _defaultBaseUrl =
      'https://class-notice-api-h7emeegnhsc0b8dx.eastasia-01.azurewebsites.net/api';
  static const String _tokenKey = 'auth_token';

  final String baseUrl;

  RoomApiService({String? baseUrl})
    : baseUrl =
          (baseUrl ?? const String.fromEnvironment('API_BASE_URL')).isNotEmpty
          ? (baseUrl ?? const String.fromEnvironment('API_BASE_URL'))
          : _defaultBaseUrl;

  Future<Map<String, dynamic>> createRoom({
    required String roomName,
    required String roomPassword,
    required String schoolCode,
    required String schoolName,
    required String schoolLevel,
    required String province,
    required String grade,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/create'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'roomName': roomName,
        'roomPassword': roomPassword,
        'schoolCode': schoolCode,
        'schoolName': schoolName,
        'schoolLevel': schoolLevel,
        'province': province,
        'grade': grade,
      }),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '방 생성에 실패했어요.'};
    }

    return {
      'ok': true,
      'message': body['message'] ?? '방이 생성됐어요.',
      'room': body['room'],
    };
  }

  Future<Map<String, dynamic>> joinRoom({
    required String roomName,
    required String roomPassword,
    required String schoolCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/join'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'roomName': roomName,
        'roomPassword': roomPassword,
        'schoolCode': schoolCode,
      }),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '방 입장에 실패했어요.'};
    }

    return {
      'ok': true,
      'message': body['message'] ?? '방 입장에 성공했어요.',
      'room': body['room'],
    };
  }

  Future<Map<String, dynamic>> listRooms({required String schoolCode}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/list'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'schoolCode': schoolCode}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '방 목록을 불러오지 못했어요.'};
    }

    return {
      'ok': true,
      'rooms': (body['rooms'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList(),
    };
  }

  Future<Map<String, dynamic>> leaveRoom({required String roomId}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/leave'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'roomId': roomId}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '방 나가기에 실패했어요.'};
    }

    return {'ok': true, 'message': body['message'] ?? '방에서 나갔어요.'};
  }

  Future<Map<String, dynamic>> createRoomInvite({required String roomId}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/invite/create'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'roomId': roomId}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '초대 링크 생성에 실패했어요.'};
    }

    final invite = body['invite'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final inviteLink = invite['inviteLink'] as String? ?? '';
    if (inviteLink.isEmpty) {
      return {'ok': false, 'message': '초대 링크 생성 결과가 올바르지 않아요.'};
    }

    return {
      'ok': true,
      'message': body['message'] ?? '초대 링크를 만들었어요.',
      'inviteLink': inviteLink,
      'expiresAt': invite['expiresAt'],
    };
  }

  Future<Map<String, dynamic>> useRoomInvite({required String inviteToken}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return {'ok': false, 'message': '로그인 정보가 없어요. 다시 로그인해주세요.'};
    }

    final response = await http.post(
      Uri.parse('$baseUrl/rooms/invite/use'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'token': inviteToken}),
    );

    final body = _decodeJson(response.body);
    if (response.statusCode >= 400 || body['success'] != true) {
      return {'ok': false, 'message': body['message'] ?? '초대 링크 입장에 실패했어요.'};
    }

    final room = body['room'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    if (room.isEmpty) {
      return {'ok': false, 'message': '방 정보가 비어 있어요. 다시 시도해주세요.'};
    }

    final schoolInfo =
        body['schoolInfo'] as Map<String, dynamic>? ?? const <String, dynamic>{};

    await prefs.setString('joined_room_info', jsonEncode(room));
    if (schoolInfo.isNotEmpty) {
      await prefs.setString('school_info', jsonEncode(schoolInfo));
    }

    return {
      'ok': true,
      'message': body['message'] ?? '초대 링크로 방에 입장했어요.',
      'room': room,
      'schoolInfo': schoolInfo,
    };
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
