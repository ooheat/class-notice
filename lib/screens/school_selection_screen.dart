import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/school_model.dart';
import '../services/auth_api_service.dart';
import '../services/school_api_service.dart';

class SchoolSelectionScreen extends StatefulWidget {
  const SchoolSelectionScreen({super.key});

  @override
  State<SchoolSelectionScreen> createState() => _SchoolSelectionScreenState();
}

class _SchoolSelectionScreenState extends State<SchoolSelectionScreen>
    with TickerProviderStateMixin {
  // 선택 상태 관리
  SchoolLevel? _selectedLevel; // 초중고 선택
  ProvinceCode? _selectedProvince; // 지역 선택
  School? _selectedSchool; // 학교 선택
  String? _selectedGrade; // 학년 선택

  // 로딩 및 데이터 관리
  bool _isLoadingSchools = false;
  List<School> _schools = [];
  String? _errorMessage;

  // 학교 이름 검색 텍스트 컨트롤러
  final TextEditingController _schoolNameController = TextEditingController();
  final AuthApiService _authApiService = AuthApiService();

  // 리스트 (UI에 표시될 항목들)
  late List<SchoolLevel> _schoolLevels;
  late List<ProvinceCode> _provinces;

  // 선택한 초중고에 따라 학년 목록이 달라짐
  List<String> get _grades {
    if (_selectedLevel?.code == 'E') {
      // 초등학교: 1~6학년
      return ['1학년', '2학년', '3학년', '4학년', '5학년', '6학년'];
    } else {
      // 중학교, 고등학교: 1~3학년
      return ['1학년', '2학년', '3학년'];
    }
  }

  // 애니메이션 컨트롤러
  late AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _schoolLevels = SchoolApiService.getSchoolLevels();
    _provinces = SchoolApiService.getProvinces();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _schoolNameController.dispose();
    super.dispose();
  }

  // 학교 검색 (지역 + 초중고 + 이름 기반)
  Future<void> _fetchSchools() async {
    if (_selectedLevel == null || _selectedProvince == null) {
      setState(() {
        _errorMessage = '초중고와 지역을 먼저 선택해주세요';
      });
      return;
    }

    final searchName = _schoolNameController.text.trim();
    if (searchName.isEmpty) {
      setState(() {
        _errorMessage = '검색할 학교 이름을 입력해주세요';
      });
      return;
    }

    setState(() {
      _isLoadingSchools = true;
      _errorMessage = null;
      _schools = [];
      _selectedSchool = null;
    });

    _fadeController.forward(from: 0.0);

    try {
      final schools = await SchoolApiService.searchSchools(
        province: _selectedProvince!.code,
        schoolLevel: _selectedLevel!.code,
        schoolName: _schoolNameController.text.trim(),
      );

      setState(() {
        _schools = schools;
        if (_schools.isEmpty) {
          _errorMessage = '검색된 학교가 없습니다';
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = '학교 검색 실패: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoadingSchools = false;
      });
    }
  }

  // 모든 선택 완료 → 저장 후 다음 화면으로
  Future<void> _saveAndNavigate() async {
    if (_selectedLevel == null ||
        _selectedProvince == null ||
        _selectedSchool == null ||
        _selectedGrade == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('모든 항목을 선택해주세요')));
      return;
    }

    try {
      // SharedPreferences에 저장
      final prefs = await SharedPreferences.getInstance();
      final schoolInfo = UserSchoolInfo(
        schoolLevel: _selectedLevel!.name,
        province: _selectedProvince!.code,
        schoolCode: _selectedSchool!.schoolCode,
        schoolName: _selectedSchool!.schoolName,
        grade: _selectedGrade!,
      );

      final schoolMap = schoolInfo.toMap();
      final saveResult = await _authApiService.saveSchoolInfo(schoolMap);
      if (!mounted) return;
      if (saveResult['ok'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(saveResult['message'] as String? ?? '저장 실패')),
        );
        return;
      }

      // 서버 저장 성공 후 로컬에도 저장
      await prefs.setString('school_info', jsonEncode(schoolMap));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_selectedSchool!.schoolName} (${_selectedGrade!})가 저장되었습니다',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // 홈 화면으로 이동
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('학교 선택'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainer,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 🎓 1단계: 초중고 선택
            _buildStepCard(
              step: 1,
              title: '초중고 선택',
              emoji: '🎓',
              isCompleted: _selectedLevel != null,
              child: _buildLevelSelection(),
            ),
            const SizedBox(height: 20),

            // 📍 2단계: 지역 선택
            _buildStepCard(
              step: 2,
              title: '지역 선택',
              emoji: '📍',
              isCompleted: _selectedProvince != null,
              child: _buildProvinceSelection(),
            ),
            const SizedBox(height: 20),

            // 🏫 3단계: 학교 검색 및 선택
            _buildStepCard(
              step: 3,
              title: '학교 선택',
              emoji: '🏫',
              isCompleted: _selectedSchool != null,
              child: _buildSchoolSearch(),
            ),
            const SizedBox(height: 20),

            // 📚 4단계: 학년 선택
            _buildStepCard(
              step: 4,
              title: '학년 선택',
              emoji: '📚',
              isCompleted: _selectedGrade != null,
              child: _buildGradeSelection(),
            ),
            const SizedBox(height: 32),

            // 완료 버튼
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: (_selectedGrade != null && _selectedSchool != null)
                    ? _saveAndNavigate
                    : null,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  '완료',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 스텝 카드 (단계별로 묶은 UI)
  Widget _buildStepCard({
    required int step,
    required String title,
    required String emoji,
    required bool isCompleted,
    required Widget child,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: isCompleted ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isCompleted ? colorScheme.primary : colorScheme.outline,
          width: isCompleted ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 제목
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$step단계: $title',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isCompleted)
                  Icon(Icons.check_circle, color: colorScheme.primary),
              ],
            ),
            const SizedBox(height: 16),
            // 내용
            child,
          ],
        ),
      ),
    );
  }

  // 1단계: 초중고 선택 (라디오 버튼)
  Widget _buildLevelSelection() {
    return Column(
      children: _schoolLevels
          .map(
            (level) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: _selectedLevel?.code == level.code
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: RadioListTile<SchoolLevel>(
                  value: level,
                  groupValue: _selectedLevel,
                  onChanged: (value) {
                    setState(() {
                      _selectedLevel = value;
                      _selectedSchool = null; // 초중고 변경 시 학교 초기화
                      _selectedGrade = null; // 학년도 초기화 (학년 범위가 달라짐)
                      _schools = [];
                    });
                  },
                  title: Text(level.name),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // 2단계: 지역 선택 (드롭다운)
  Widget _buildProvinceSelection() {
    return DropdownButton<ProvinceCode>(
      isExpanded: true,
      hint: const Text('지역을 선택해주세요'),
      value: _selectedProvince,
      items: _provinces
          .map(
            (province) =>
                DropdownMenuItem(value: province, child: Text(province.name)),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedProvince = value;
          _selectedSchool = null; // 지역 변경 시 학교 초기화
          _schools = [];
        });
      },
    );
  }

  // 3단계: 학교 검색 및 선택
  Widget _buildSchoolSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 학교 이름 입력 필드
        TextField(
          controller: _schoolNameController,
          decoration: InputDecoration(
            hintText: '학교 이름을 입력하세요 (예: 대구중학교)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _schoolNameController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _schoolNameController.clear();
                        _schools = [];
                        _selectedSchool = null;
                        _errorMessage = null;
                      });
                    },
                  )
                : null,
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _fetchSchools(),
          onChanged: (_) => setState(() {}), // suffixIcon 갱신용
        ),
        const SizedBox(height: 12),

        // 검색 버튼
        SizedBox(
          height: 44,
          child: FilledButton.tonal(
            onPressed: (_selectedLevel != null && _selectedProvince != null)
                ? _fetchSchools
                : null,
            child: _isLoadingSchools
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('학교 검색'),
          ),
        ),
        const SizedBox(height: 12),

        // 오류 메시지
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Colors.orange[900], fontSize: 14),
              ),
            ),
          ),

        // 검색 결과
        if (_schools.isNotEmpty)
          SizedBox(
            height: 200,
            child: FadeTransition(
              opacity: _fadeController,
              child: ListView.builder(
                itemCount: _schools.length,
                itemBuilder: (context, index) {
                  final school = _schools[index];
                  final isSelected =
                      _selectedSchool?.schoolCode == school.schoolCode;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        title: Text(school.schoolName),
                        selected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedSchool = school;
                          });
                        },
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  // 4단계: 학년 선택 (라디오 버튼)
  Widget _buildGradeSelection() {
    return Column(
      children: _grades
          .map(
            (grade) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: _selectedGrade == grade
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: RadioListTile<String>(
                  value: grade,
                  groupValue: _selectedGrade,
                  onChanged: (value) {
                    setState(() {
                      _selectedGrade = value;
                    });
                  },
                  title: Text(grade),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
