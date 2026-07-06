import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/school_model.dart';
import '../services/room_api_service.dart';
import 'joined_room_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _roomPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final RoomApiService _roomApiService = RoomApiService();

  UserSchoolInfo? _schoolInfo;
  bool _isLoading = false;

  bool _isRoomNameValid(String value) {
    return value.trim().length >= 2;
  }

  bool _isRoomPasswordValid(String value) {
    return value.length >= 4;
  }

  bool _isPasswordConfirmed() {
    final roomPassword = _roomPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;
    return confirmPassword.isEmpty || roomPassword == confirmPassword;
  }

  @override
  void initState() {
    super.initState();
    _loadSchoolInfo();
  }

  Future<void> _loadSchoolInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSchoolInfo = prefs.getString('school_info');
    if (rawSchoolInfo == null || rawSchoolInfo.isEmpty) {
      return;
    }

    final decoded = jsonDecode(rawSchoolInfo) as Map<String, dynamic>;
    setState(() {
      _schoolInfo = UserSchoolInfo.fromMap(decoded);
    });
  }

  Future<void> _createRoom() async {
    final schoolInfo = _schoolInfo;
    if (schoolInfo == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('학교 정보를 먼저 선택해주세요.')));
      return;
    }

    final roomName = _roomNameController.text.trim();
    final roomPassword = _roomPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (roomName.length < 2) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('방 이름은 2글자 이상 입력해주세요.')));
      return;
    }

    if (roomPassword.length < 4) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('방 비밀번호는 4자 이상 입력해주세요.')));
      return;
    }

    if (roomPassword != confirmPassword) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('방 비밀번호 확인이 일치하지 않아요.')));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _roomApiService.createRoom(
        roomName: roomName,
        roomPassword: roomPassword,
        schoolCode: schoolInfo.schoolCode,
        schoolName: schoolInfo.schoolName,
        schoolLevel: schoolInfo.schoolLevel,
        province: schoolInfo.province,
        grade: schoolInfo.grade,
      );

      if (!mounted) return;

      if (result['ok'] == true) {
        final roomInfo = result['room'] as Map<String, dynamic>? ?? {};
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('joined_room_info', jsonEncode(roomInfo));
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] as String? ?? '방이 생성됐어요.')),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => JoinedRoomScreen(roomInfo: roomInfo),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] as String? ?? '방 생성에 실패했어요.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방 생성 중 문제가 생겼어요. 다시 시도해주세요.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    _roomPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final schoolText = _schoolInfo == null
        ? '학교 정보 없음'
        : '${_schoolInfo!.schoolName} (${_schoolInfo!.grade})';
    final roomNameValid = _isRoomNameValid(_roomNameController.text);
    final roomPasswordValid = _isRoomPasswordValid(
      _roomPasswordController.text,
    );
    final passwordMatches = _isPasswordConfirmed();
    final canSubmit =
        !_isLoading &&
        _schoolInfo != null &&
        roomNameValid &&
        roomPasswordValid &&
        passwordMatches &&
        _confirmPasswordController.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('방 만들기'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '선택한 학교에서만 방 생성 가능: $schoolText',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _roomNameController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '방 이름',
                hintText: '예: 1학년 3반',
                border: OutlineInputBorder(),
              ),
            ),
            if (!roomNameValid && _roomNameController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                '방 이름은 2글자 이상 입력해주세요.',
                style: TextStyle(color: Colors.red, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _roomPasswordController,
              onChanged: (_) => setState(() {}),
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '방 비밀번호',
                hintText: '4자 이상',
                border: OutlineInputBorder(),
              ),
            ),
            if (!roomPasswordValid &&
                _roomPasswordController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                '방 비밀번호는 4자 이상 입력해주세요.',
                style: TextStyle(color: Colors.red, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPasswordController,
              onChanged: (_) => setState(() {}),
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '방 비밀번호 확인',
                border: OutlineInputBorder(),
              ),
            ),
            if (!passwordMatches) ...[
              const SizedBox(height: 8),
              const Text(
                '방 비밀번호 확인이 일치하지 않아요.',
                style: TextStyle(color: Colors.red, fontSize: 13),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: canSubmit ? _createRoom : null,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('방 생성하기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
