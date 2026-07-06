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
  final TextEditingController _searchController = TextEditingController();
  final RoomApiService _roomApiService = RoomApiService();

  UserSchoolInfo? _schoolInfo;
  bool _isLoading = false;
  bool _isRoomListLoading = false;
  List<Map<String, dynamic>> _roomList = [];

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
    final schoolInfo = UserSchoolInfo.fromMap(decoded);
    setState(() {
      _schoolInfo = schoolInfo;
    });
    await _loadRoomList(schoolInfo.schoolCode);
  }

  Future<void> _loadRoomList(String schoolCode) async {
    setState(() {
      _isRoomListLoading = true;
    });

    try {
      final result = await _roomApiService.listRooms(schoolCode: schoolCode);
      if (!mounted) return;
      if (result['ok'] == true) {
        setState(() {
          _roomList = (result['rooms'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
        });
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] as String? ?? '방 목록을 불러오지 못했어요.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('방 목록을 불러오는 중 문제가 생겼어요.')));
    } finally {
      if (mounted) {
        setState(() {
          _isRoomListLoading = false;
        });
      }
    }
  }

  Future<void> _joinRoom({
    required String roomName,
    required String roomPassword,
  }) async {
    final schoolInfo = _schoolInfo;
    if (schoolInfo == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('학교 정보를 먼저 선택해주세요.')));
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

  Future<void> _showPasswordDialog(Map<String, dynamic> room) async {
    final roomName = room['roomName'] as String? ?? '';
    if (roomName.isEmpty) {
      return;
    }

    final passwordController = TextEditingController();
    var isSubmitting = false;

    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final canSubmit =
                !isSubmitting && passwordController.text.length >= 4;

            return AlertDialog(
              title: Text(roomName),
              content: TextField(
                controller: passwordController,
                onChanged: (_) => setDialogState(() {}),
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '방 비밀번호',
                  hintText: '4자 이상',
                  border: OutlineInputBorder(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('취소'),
                ),
                FilledButton(
                  onPressed: canSubmit
                      ? () {
                          setDialogState(() {
                            isSubmitting = true;
                          });
                          Navigator.of(
                            dialogContext,
                          ).pop(passwordController.text);
                        }
                      : null,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('완료'),
                ),
              ],
            );
          },
        );
      },
    );

    passwordController.dispose();

    if (password == null || password.isEmpty) {
      return;
    }

    await _joinRoom(roomName: roomName, roomPassword: password);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchText = _searchController.text.trim().toLowerCase();
    final schoolText = _schoolInfo == null
        ? '학교 정보 없음'
        : '${_schoolInfo!.schoolName} (${_schoolInfo!.grade})';
    final filteredRooms = _roomList.where((room) {
      final roomName = (room['roomName'] as String? ?? '').toLowerCase();
      return searchText.isEmpty || roomName.contains(searchText);
    }).toList();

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    '비공개방 목록',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: _schoolInfo == null || _isRoomListLoading
                      ? null
                      : () => _loadRoomList(_schoolInfo!.schoolCode),
                  child: const Text('새로고침'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '방 이름 검색',
                hintText: '예: 1학년 3반',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            if (_isRoomListLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_roomList.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: const Text('아직 생성된 방이 없어요.'),
              )
            else if (filteredRooms.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: const Text('검색 결과가 없어요.'),
              )
            else
              ...filteredRooms.map((room) {
                final roomName = room['roomName'] as String? ?? '이름 없는 방';
                final schoolName = room['schoolName'] as String? ?? '';
                final grade = room['grade'] as String? ?? '';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(roomName),
                    subtitle: Text('$schoolName · $grade'),
                    onTap: _isLoading ? null : () => _showPasswordDialog(room),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
