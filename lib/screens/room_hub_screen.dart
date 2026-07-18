import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/school_model.dart';
import '../services/auth_api_service.dart';
import 'create_room_screen.dart';
import 'joined_room_screen.dart';
import 'join_room_screen.dart';

class RoomHubScreen extends StatefulWidget {
  const RoomHubScreen({super.key});

  @override
  State<RoomHubScreen> createState() => _RoomHubScreenState();
}

class _RoomHubScreenState extends State<RoomHubScreen> {
  final AuthApiService _authApiService = AuthApiService();
  UserSchoolInfo? _schoolInfo;
  bool _isLoggingOut = false;
  bool _routedToJoinedRoom = false;

  @override
  void initState() {
    super.initState();
    _loadSchoolInfo();
  }

  Future<void> _loadSchoolInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSchoolInfo = prefs.getString('school_info');
    final rawJoinedRoomInfo = prefs.getString('joined_room_info');
    if (rawSchoolInfo == null || rawSchoolInfo.isEmpty) {
      return;
    }

    final decoded = jsonDecode(rawSchoolInfo) as Map<String, dynamic>;
    setState(() {
      _schoolInfo = UserSchoolInfo.fromMap(decoded);
    });

    if (_routedToJoinedRoom ||
        rawJoinedRoomInfo == null ||
        rawJoinedRoomInfo.isEmpty) {
      return;
    }

    try {
      final joinedRoomInfo =
          jsonDecode(rawJoinedRoomInfo) as Map<String, dynamic>;
      _routedToJoinedRoom = true;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => JoinedRoomScreen(roomInfo: joinedRoomInfo),
        ),
      );
    } catch (_) {
      // joined_room_info가 깨진 경우는 무시하고 방 선택 화면을 그대로 보여줍니다.
    }
  }

  void _goToSchoolSelection() {
    Navigator.of(context).pushReplacementNamed('/school-selection');
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) {
      return;
    }

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('로그아웃'),
          content: const Text('로그아웃을 하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('아니오'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('예'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !mounted) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그아웃 중 문제가 생겼어요. 다시 시도해주세요.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final schoolName = _schoolInfo?.schoolName ?? '학교 정보 없음';
    final grade = _schoolInfo?.grade ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('방 선택'), centerTitle: true),
      body: Padding(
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
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '선택한 학교: $schoolName ($grade)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: _goToSchoolSelection,
                    child: const Text('다시 선택'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                  );
                },
                icon: const Icon(Icons.add_home_outlined),
                label: const Text('방 만들기'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const JoinRoomScreen()),
                  );
                },
                icon: const Icon(Icons.meeting_room_outlined),
                label: const Text('방 입장'),
              ),
            ),
            const Spacer(),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isLoggingOut ? null : _confirmLogout,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: _isLoggingOut
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('로그아웃'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
