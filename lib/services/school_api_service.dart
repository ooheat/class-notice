import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/school_model.dart';

class SchoolApiService {
  static const String _defaultBaseUrl =
      'https://class-notice-api-h7emeegnhsc0b8dx.eastasia-01.azurewebsites.net/api';

  static String _getBaseUrl() {
    final envBaseUrl = const String.fromEnvironment('API_BASE_URL');
    if (envBaseUrl.isNotEmpty) {
      return envBaseUrl;
    }
    return _defaultBaseUrl;
  }

  // 학교 종류 코드 → 이름 매핑 (NEIS API에 전달할 때 사용)
  static final Map<String, String> _schoolLevelCodeToName = {
    'E': '초등학교',
    'M': '중학교',
    'H': '고등학교',
  };

  // 시도교육청 코드 목록 (NEIS API 공식 코드)
  static final Map<String, String> _provinceMap = {
    'B10': '서울특별시',
    'C10': '부산광역시',
    'D10': '대구광역시',
    'E10': '인천광역시',
    'F10': '광주광역시',
    'G10': '대전광역시',
    'H10': '울산광역시',
    'I10': '세종특별자치시',
    'J10': '경기도',
    'K10': '강원특별자치도',
    'M10': '충청북도',
    'N10': '충청남도',
    'P10': '전북특별자치도',
    'Q10': '전라남도',
    'R10': '경상북도',
    'S10': '경상남도',
    'T10': '제주특별자치도',
  };

  /// 학교 검색 (시도 + 레벨 + 학교이름 기준)
  /// [province]: 시도 코드 (예: 'B10')
  /// [schoolLevel]: 초중고 (예: 'E', 'M', 'H')
  /// [schoolName]: 검색할 학교 이름 (입력하면 서버 필터링)
  static Future<List<School>> searchSchools({
    required String province,
    required String schoolLevel,
    String? schoolName,
  }) async {
    try {
      final String normalizedLevel = schoolLevel.trim().toUpperCase();
      if (!_schoolLevelCodeToName.containsKey(normalizedLevel)) {
        throw Exception('잘못된 학교 종류입니다.');
      }

      final uri = Uri.parse('${_getBaseUrl()}/schools/search');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'province': province,
              'schoolLevel': normalizedLevel,
              if (schoolName != null && schoolName.isNotEmpty)
                'schoolName': schoolName,
            }),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('API 요청 시간 초과 (10초)'),
          );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] != true) {
          throw Exception(data['message'] ?? '학교 검색에 실패했어요.');
        }

        final List<dynamic> rows =
            data['schools'] as List<dynamic>? ?? const [];
        return rows
            .whereType<Map<String, dynamic>>()
            .map(School.fromJson)
            .toList();
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'API 호출 실패: ${response.statusCode}');
    } catch (e) {
      throw Exception('학교 검색 오류: $e');
    }
  }

  /// 시도 목록 반환
  static List<ProvinceCode> getProvinces() {
    return _provinceMap.entries
        .map((e) => ProvinceCode(code: e.key, name: e.value))
        .toList();
  }

  /// 초중고 레벨 목록
  static List<SchoolLevel> getSchoolLevels() {
    return [
      SchoolLevel(code: 'E', name: '초등학교'),
      SchoolLevel(code: 'M', name: '중학교'),
      SchoolLevel(code: 'H', name: '고등학교'),
    ];
  }
}
