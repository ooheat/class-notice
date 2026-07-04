import 'package:flutter/material.dart';
import '../services/auth_api_service.dart';
import 'email_verification_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController = TextEditingController();
  final AuthApiService _authApiService = AuthApiService();

  bool _isSaving = false;
  bool _isCheckingId = false;
  bool? _isIdAvailable;
  String _idCheckMessage = '';

  bool _isIdValid(String value) {
    return value.length >= 6 && RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value);
  }

  bool _isPasswordValid(String value) {
    return value.length >= 8;
  }

  bool _isEmailValid(String value) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  }

  bool _isPasswordConfirmed() {
    final String password = _passwordController.text;
    final String passwordConfirm = _passwordConfirmController.text;
    return passwordConfirm.isEmpty || password == passwordConfirm;
  }

  Future<void> _checkIdDuplicate() async {
    final String idValue = _idController.text.trim();
    if (!_isIdValid(idValue)) {
      setState(() {
        _isIdAvailable = false;
        _idCheckMessage = '아이디 형식을 먼저 맞춰주세요.';
      });
      return;
    }

    setState(() {
      _isCheckingId = true;
    });

    final result = await _authApiService.checkUserId(idValue);
    if (!mounted) {
      return;
    }

    setState(() {
      _isCheckingId = false;
      _isIdAvailable = result['available'] == true;
      _idCheckMessage = result['message'] as String? ?? '';
    });
  }

  Future<void> _saveSignupData() async {
    final String nameValue = _nameController.text.trim();
    final String idValue = _idController.text.trim();
    final String emailValue = _emailController.text.trim();
    final String passwordValue = _passwordController.text;

    if (nameValue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이름을 입력해주세요.')),
      );
      return;
    }

    if (!_isEmailValid(emailValue)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이메일 형식을 확인해주세요.')),
      );
      return;
    }

    final checkResult = await _authApiService.checkUserId(idValue);
    if (checkResult['available'] != true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(checkResult['message'] as String? ?? '아이디 중복 확인에 실패했어요.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // 1단계: 인증 코드 발송
      final sendVerifResult = await _authApiService.sendVerificationCode(emailValue);

      if (!mounted) return;

      if (sendVerifResult['ok'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(sendVerifResult['message'] as String? ?? '인증코드 발송에 실패했어요.')),
        );
        return;
      }

      // 2단계: 인증 화면으로 이동
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => EmailVerificationScreen(
            displayName: nameValue,
            userId: idValue,
            email: emailValue,
            password: passwordValue,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류: ${e.toString()}')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool idIsValid = _isIdValid(_idController.text);
    final bool emailIsValid = _isEmailValid(_emailController.text.trim());
    final bool passwordIsValid = _isPasswordValid(_passwordController.text);
    final bool passwordMatches = _isPasswordConfirmed();
    final bool canSubmit =
        _nameController.text.trim().isNotEmpty &&
        idIsValid &&
      emailIsValid &&
        passwordIsValid &&
        passwordMatches &&
        _passwordConfirmController.text.isNotEmpty &&
      _isIdAvailable == true &&
        !_isSaving;

    return Scaffold(
      appBar: AppBar(
        title: const Text('회원가입'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
                          Icons.person_add_alt_1_outlined,
                          color: colorScheme.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        '회원가입',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '이름, 아이디, 비밀번호, 비밀번호 확인을 차례로 입력해요.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.black54,
                              height: 1.4,
                            ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        onChanged: (_) {
                          setState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: '이름',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _idController,
                        // 중복 확인 중에는 입력칸을 잠가서 수정을 막습니다.
                        enabled: !_isCheckingId,
                        onChanged: (_) {
                          setState(() {
                            // 아이디를 바꾸면 이전 중복 확인 결과를 초기화합니다.
                            _isIdAvailable = null;
                            _idCheckMessage = '';
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: '아이디',
                          hintText: '알파벳과 숫자만 사용',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.visiblePassword,
                      ),
                      if (!idIsValid && _idController.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '아이디는 6글자 이상이고 알파벳과 숫자만 써서 만들어주세요.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          // 아이디 형식이 맞고, 확인 중이 아닐 때만 버튼 활성화
                          onPressed: idIsValid && !_isCheckingId ? _checkIdDuplicate : null,
                          child: _isCheckingId
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('아이디 중복 확인'),
                        ),
                      ),
                      if (_idCheckMessage.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          _idCheckMessage,
                          style: TextStyle(
                            color: _isIdAvailable == true ? Colors.green : Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _emailController,
                        onChanged: (_) {
                          setState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: '이메일',
                          hintText: 'example@email.com',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      if (!emailIsValid && _emailController.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '이메일 형식이 올바르지 않아요.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        onChanged: (_) {
                          setState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: '비밀번호',
                          border: OutlineInputBorder(),
                        ),
                        obscureText: true,
                      ),
                      if (!passwordIsValid && _passwordController.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '비밀번호는 8글자 이상으로 입력해주세요.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordConfirmController,
                        onChanged: (_) {
                          setState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: '비밀번호 확인',
                          border: OutlineInputBorder(),
                        ),
                        obscureText: true,
                      ),
                      if (!passwordMatches) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '비밀번호가 서로 같지 않아요. 다시 확인해주세요.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: canSubmit ? _saveSignupData : null,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('회원가입 완료'),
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
    );
  }
}