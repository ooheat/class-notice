import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_screen.dart';
import '../services/auth_api_service.dart';
import '../services/room_api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // 컨트롤러(controller): 입력칸에 적힌 내용을 읽어오는 도구
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _pwController = TextEditingController();
  final AuthApiService _authApiService = AuthApiService();
  final RoomApiService _roomApiService = RoomApiService();

  bool _isLoading = false;

  bool _isIdValid(String value) {
    return value.length >= 6 && RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value);
  }

  Future<void> _login() async {
    final id = _idController.text.trim();
    final pw = _pwController.text;

    if (!_isIdValid(id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('아이디 형식을 확인해주세요.')),
      );
      return;
    }

    if (pw.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('비밀번호는 8자 이상 입력해주세요.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authApiService.login(userId: id, password: pw);
      if (!mounted) return;

      if (result['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] as String? ?? '로그인 성공!')),
        );
        
        // SharedPreferences에서 학교 정보 확인
        final prefs = await SharedPreferences.getInstance();
        final schoolInfo = prefs.getString('school_info');
        
        if (!mounted) return;
        
        final pendingInviteToken = prefs.getString('pending_invite_token');
        if (pendingInviteToken != null && pendingInviteToken.isNotEmpty) {
          final inviteResult = await _roomApiService.useRoomInvite(
            inviteToken: pendingInviteToken,
          );
          if (!mounted) return;

          if (inviteResult['ok'] == true) {
            await prefs.remove('pending_invite_token');
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  inviteResult['message'] as String? ?? '초대 링크로 방에 입장했어요.',
                ),
              ),
            );
            Navigator.of(context).pushReplacementNamed('/home');
            return;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                inviteResult['message'] as String? ?? '초대 링크 입장에 실패했어요.',
              ),
            ),
          );
        }

        // 학교 정보가 없으면 학교 선택 화면으로, 있으면 홈 화면으로 이동
        if (schoolInfo == null || schoolInfo.isEmpty) {
          Navigator.of(context).pushReplacementNamed('/school-selection');
        } else {
          Navigator.of(context).pushReplacementNamed('/home');
        }
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] as String? ?? '로그인에 실패했어요.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인 중 문제가 생겼어요. 다시 시도해주세요.')),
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
    // 화면을 벗어날 때 컨트롤러를 깨끗이 정리
    _idController.dispose();
    _pwController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final canLogin =
      _isIdValid(_idController.text.trim()) &&
      _pwController.text.length >= 8 &&
      !_isLoading;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF7F9FC), Color(0xFFEAF0FF)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  elevation: 6,
                  shadowColor: Colors.black12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.campaign_outlined,
                            color: colorScheme.primary,
                            size: 28,
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          '학급 알리미',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '공지와 질문을 한곳에서 확인하는 우리 반 앱',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.black54,
                              ),
                        ),

                        const SizedBox(height: 28),

                        // 아이디 입력칸
                        TextField(
                          controller: _idController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: '아이디',
                            hintText: '알파벳과 숫자만 입력',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.visiblePassword,
                        ),

                        const SizedBox(height: 16),

                        // 비밀번호 입력칸 (obscureText: 점●●●으로 가림)
                        TextField(
                          controller: _pwController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: '비밀번호',
                            border: OutlineInputBorder(),
                          ),
                          obscureText: true,
                        ),

                        const SizedBox(height: 20),

                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: canLogin ? _login : null,
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('로그인'),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Center(
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SignupScreen(),
                                ),
                              );
                            },
                            child: const Text('회원가입'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
