import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/school_model.dart';
import '../services/room_api_service.dart';
import 'joined_room_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final TextEditingController _roomNameController = TextEditingController();
  final TextEditingController _roomPasswordController = TextEditingController();
  final RoomApiService _roomApiService = RoomApiService();

  UserSchoolInfo? _schoolInfo;
  bool _isLoading = false;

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

  Future<void> _joinRoom() async {
    final schoolInfo = _schoolInfo;
    if (schoolInfo == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('학교 정보를 먼저 선택해주세요.')));
      return;
    }

    final roomName = _roomNameController.text.trim();
    final roomPassword = _roomPasswordController.text;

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

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _roomApiService.joinRoom(
        roomName: roomName,
        roomPassword: roomPassword,
        schoolCode: schoolInfo.schoolCode,
      );

      if (!mounted) return;

      if (result['ok'] == true) {
        final prefs = await SharedPreferences.getInstance();
        if (!mounted) return;
        await prefs.setString(
          'joined_room_info',
          jsonEncode(result['room'] as Map<String, dynamic>? ?? {}),
        );
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] as String? ?? '방 입장에 성공했어요.'),
          ),
        );
        final roomInfo = result['room'] as Map<String, dynamic>? ?? {};
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => JoinedRoomScreen(roomInfo: roomInfo),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] as String? ?? '방 입장에 실패했어요.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방 입장 중 문제가 생겼어요. 다시 시도해주세요.')),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roomName = _roomNameController.text.trim();
    final roomPassword = _roomPasswordController.text;
    final schoolText = _schoolInfo == null
        ? '학교 정보 없음'
        : '${_schoolInfo!.schoolName} (${_schoolInfo!.grade})';
    final canSubmit =
        !_isLoading &&
        _schoolInfo != null &&
        roomName.length >= 2 &&
        roomPassword.length >= 4;

    return Scaffold(
      appBar: AppBar(title: const Text('방 입장'), centerTitle: true),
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
                '선택한 학교에서만 방 입장 가능: $schoolText',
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
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: canSubmit ? _joinRoom : null,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('입장하기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
