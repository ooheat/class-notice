import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/school_model.dart';
import 'create_room_screen.dart';
import 'joined_room_screen.dart';
import 'join_room_screen.dart';

class RoomHubScreen extends StatefulWidget {
  const RoomHubScreen({super.key});

  @override
  State<RoomHubScreen> createState() => _RoomHubScreenState();
}

class _RoomHubScreenState extends State<RoomHubScreen> {
  UserSchoolInfo? _schoolInfo;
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
          ],
        ),
      ),
    );
  }
}
