// NEIS API에서 받아오는 학교 데이터 모델

class SchoolLevel {
  final String code; // 초: 'E', 중: 'M', 고: 'H'
  final String name;

  SchoolLevel({required this.code, required this.name});
}

// 시도교육청 코드 (지역)
class ProvinceCode {
  final String code; // 예: 'DGE' (대구), 'SEL' (서울)
  final String name;

  ProvinceCode({required this.code, required this.name});
}

// NEIS API에서 받는 학교 정보
class School {
  final String schoolCode; // 학교 고유 코드
  final String schoolName;
  final String province; // 시도 코드
  final String schoolLevel; // 초/중/고

  School({
    required this.schoolCode,
    required this.schoolName,
    required this.province,
    required this.schoolLevel,
  });

  // JSON을 School 객체로 변환
  factory School.fromJson(Map<String, dynamic> json) {
    return School(
      schoolCode: json['SD_SCHUL_CODE'] ?? '',
      schoolName: json['SCHUL_NM'] ?? '',
      province: json['ATPT_OFCDC_SC_CODE'] ?? '',
      schoolLevel: json['SCHUL_KND_SC_NM'] ?? '',
    );
  }
}

// 사용자 선택한 학교 정보 (SharedPreferences에 저장할 데이터)
class UserSchoolInfo {
  final String schoolLevel; // 초/중/고
  final String province; // 시도 코드
  final String schoolCode; // 학교 코드
  final String schoolName;
  final String grade; // 학년 (1~6)

  UserSchoolInfo({
    required this.schoolLevel,
    required this.province,
    required this.schoolCode,
    required this.schoolName,
    required this.grade,
  });

  // Map으로 변환 (SharedPreferences 저장용)
  Map<String, dynamic> toMap() {
    return {
      'schoolLevel': schoolLevel,
      'province': province,
      'schoolCode': schoolCode,
      'schoolName': schoolName,
      'grade': grade,
    };
  }

  // Map에서 UserSchoolInfo 복원
  factory UserSchoolInfo.fromMap(Map<String, dynamic> map) {
    return UserSchoolInfo(
      schoolLevel: map['schoolLevel'] ?? '',
      province: map['province'] ?? '',
      schoolCode: map['schoolCode'] ?? '',
      schoolName: map['schoolName'] ?? '',
      grade: map['grade'] ?? '',
    );
  }
}
