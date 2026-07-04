import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/school_model.dart';

class SchoolApiService {
  // NEIS API 기본 URL
  static const String _baseUrl = 'https://open.neis.go.kr/hub/schoolInfo';

  // API 키는 .env 파일에서 불러오기
  static String _getApiKey() {
    return dotenv.env['NEIS_API_KEY'] ?? '';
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
      final String apiKey = _getApiKey();
      if (apiKey.isEmpty) {
        throw Exception('NEIS_API_KEY가 .env 파일에 없습니다.');
      }

      // schoolLevel code를 name으로 변환 (NEIS API는 학교 종류명을 사용)
      final String schoolLevelName = _schoolLevelCodeToName[schoolLevel] ?? '';
      if (schoolLevelName.isEmpty) {
        throw Exception('잘못된 학교 종류입니다.');
      }

      // NEIS API 호출 - Uri.https()로 한글 자동 인코딩
      final uri = Uri.https('open.neis.go.kr', '/hub/schoolInfo', {
        'KEY': apiKey,
        'Type': 'json',
        'pIndex': '1',
        'pSize': '50',
        'ATPT_OFCDC_SC_CODE': province,
        'SCHUL_KND_SC_NM': schoolLevelName,
        // 학교 이름이 있으면 서버에서 바로 필터링 (결과 수 줄어서 빠름)
        if (schoolName != null && schoolName.isNotEmpty) 'SCHUL_NM': schoolName,
      });

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('API 요청 시간 초과 (10초)'),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // NEIS API 응답에 에러 코드가 있으면 빈 목록 반환
        if (data.containsKey('RESULT')) {
          final code = data['RESULT']['CODE'] as String? ?? '';
          if (code != 'INFO-000') return [];
        }

        // NEIS API 응답 구조: { "schoolInfo": [ {head}, {row: [...]} ] }
        if (data.containsKey('schoolInfo')) {
          final List<dynamic> rowSection = data['schoolInfo'];
          // 두 번째 항목이 실제 데이터
          final rows = rowSection.length > 1
              ? (rowSection[1]['row'] as List<dynamic>? ?? [])
              : [];
          return rows
              .map((json) => School.fromJson(json as Map<String, dynamic>))
              .toList();
        }

        return [];
      } else {
        throw Exception('API 호출 실패: ${response.statusCode}');
      }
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
