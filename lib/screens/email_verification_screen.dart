import 'dart:async';

import 'package:flutter/material.dart';
import 'package:class_notice/services/auth_api_service.dart';

class EmailVerificationScreen extends StatefulWidget {
  // 회원가입 정보 (인증 후 저장할 데이터)
  final String displayName;
  final String userId;
  final String email;
  final String password;

  const EmailVerificationScreen({
    Key? key,
    required this.displayName,
    required this.userId,
    required this.email,
    required this.password,
  }) : super(key: key);

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _authService = AuthApiService();
  final _codeController = TextEditingController();

  Timer? _timer;
  int _remainingSeconds = 600; // 10분 = 600초
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  // 10분 타이머 시작
  void _startTimer() {
    _remainingSeconds = 600;
    _errorMessage = null;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _remainingSeconds--;
      });

      // 10분이 지났으면 타이머 중지
      if (_remainingSeconds <= 0) {
        timer.cancel();
      }
    });
  }

  // 남은 시간 표시 (mm:ss 형식)
  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  // 인증 코드 입력 검증 (6자리 숫자만)
  bool _isValidCode(String code) {
    return code.length == 6 && int.tryParse(code) != null;
  }

  // 인증 확인 버튼
  Future<void> _handleVerify() async {
    if (!_isValidCode(_codeController.text)) {
      setState(() {
        _errorMessage = '6자리 숫자를 입력해주세요';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final result = await _authService.verifyCode(
        email: widget.email,
        code: _codeController.text,
        displayName: widget.displayName,
        userId: widget.userId,
        password: widget.password,
      );

      if (!mounted) return;

      if (result['ok'] == true) {
        // 인증 성공 - 홈 화면으로 이동
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? '회원가입 완료!')),
        );
        Navigator.of(context).pushReplacementNamed('/login');
      } else {
        setState(() {
          _errorMessage = result['message'] ?? '인증에 실패했어요';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '오류: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  // 재발송 버튼
  Future<void> _handleResend() async {
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final result = await _authService.sendVerificationCode(widget.email);

      if (!mounted) return;

      if (result['ok'] == true) {
        // 타이머 재시작
        _startTimer();
        setState(() {
          _codeController.clear();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? '인증코드를 다시 전송했습니다')),
        );
      } else {
        setState(() {
          _errorMessage = result['message'] ?? '재발송에 실패했어요';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = '오류: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF007AFF); // iOS 파랑
    const textColor = Color(0xFF333333);
    const lightGrayColor = Color(0xFFF5F5F5);

    final isExpired = _remainingSeconds <= 0;
    final isCodeValid = _isValidCode(_codeController.text);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: textColor),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        title: const Text(
          '이메일 인증',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 안내 문구
              Text(
                '${widget.email}로 인증코드를 전송했어요.',
                style: const TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '이메일에서 받은 6자리 코드를 입력해주세요.',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 32),

              // 남은 시간 표시
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isExpired ? Color(0xFFFFEBEE) : lightGrayColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '남은 시간',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(_remainingSeconds),
                      style: TextStyle(
                        color: isExpired ? Colors.red : primaryColor,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isExpired)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '인증코드가 만료되었습니다',
                          style: TextStyle(
                            color: Colors.red[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 인증 코드 입력 필드
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                enabled: !isExpired && !_isVerifying,
                onChanged: (_) {
                  setState(() {
                    _errorMessage = null;
                  });
                },
                decoration: InputDecoration(
                  hintText: '000000',
                  hintStyle: TextStyle(color: Colors.grey[400], fontSize: 18),
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: primaryColor, width: 2),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              // 에러 메시지
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // 인증 확인 버튼
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (isCodeValid && !isExpired && !_isVerifying)
                      ? _handleVerify
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    disabledBackgroundColor: Colors.grey[300],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          '인증 확인',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 12),

              // 재발송 버튼
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: !_isResending ? _handleResend : null,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey[300]!),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isResending
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          '재발송',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 24),

              // 팁
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: lightGrayColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '💡',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '이메일을 받지 못했나요? 스팸 폴더를 확인해보세요.',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
