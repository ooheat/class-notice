import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/room_api_service.dart';

class JoinedRoomScreen extends StatefulWidget {
  const JoinedRoomScreen({super.key, required this.roomInfo, this.enterMessage});

  final Map<String, dynamic> roomInfo;
  final String? enterMessage;

  @override
  State<JoinedRoomScreen> createState() => _JoinedRoomScreenState();
}

class _JoinedRoomScreenState extends State<JoinedRoomScreen> {
  final RoomApiService _roomApiService = RoomApiService();
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    final message = widget.enterMessage;
    if (message == null || message.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    });
  }

  Future<void> _leaveRoom() async {
    final roomId = widget.roomInfo['id'] as String? ?? '';
    if (roomId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방 정보가 올바르지 않아요. 다시 로그인해주세요.')),
      );
      return;
    }

    setState(() {
      _isLeaving = true;
    });

    try {
      final result = await _roomApiService.leaveRoom(roomId: roomId);
      if (!mounted) return;

      if (result['ok'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('joined_room_info');
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] as String? ?? '방에서 나갔어요.')),
        );
        Navigator.of(context).pushReplacementNamed('/home');
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] as String? ?? '방 나가기에 실패했어요.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방 나가기 중 문제가 생겼어요. 다시 시도해주세요.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLeaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomName = widget.roomInfo['roomName'] as String? ?? '방 이름 없음';
    final schoolName = widget.roomInfo['schoolName'] as String? ?? '학교 정보 없음';
    final grade = widget.roomInfo['grade'] as String? ?? '-';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('내 방'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(roomName, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '$schoolName · $grade',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '현재 이 방에 입장한 상태예요.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('다음 단계에서 이 화면에 공지/질문/과제 게시판을 붙일 예정이에요.'),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: _isLeaving ? null : _leaveRoom,
                child: _isLeaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('방 나가기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
