import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/email_verification_screen.dart';
import 'screens/school_selection_screen.dart';
import 'screens/room_hub_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env'); // .env 파일 로드
  runApp(const ClassNoticeApp());
}

class ClassNoticeApp extends StatelessWidget {
  const ClassNoticeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '학급 알리미',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        // Noto Sans KR 폰트 (google_fonts가 자동으로 다운로드 → web/iOS/Android 모두 작동)
        // 애플 감성: 작아질수록 weight 올리기
        textTheme: GoogleFonts.notoSansKrTextTheme().copyWith(
          titleLarge: GoogleFonts.notoSansKr(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            height: 1.5,
          ),
          titleMedium: GoogleFonts.notoSansKr(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            height: 1.5,
          ),
          bodyLarge: GoogleFonts.notoSansKr(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: const Color(0xDD000000),
          ),
          bodyMedium: GoogleFonts.notoSansKr(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: const Color(0xDD000000),
          ),
          bodySmall: GoogleFonts.notoSansKr(
            fontSize: 12,
            fontWeight: FontWeight.w500, // 작은 글씨 → weight 올려서 얇아짐 방지
            height: 1.6,
            color: const Color(0x8A000000),
          ),
          labelSmall: GoogleFonts.notoSansKr(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            height: 1.6,
          ),
        ),
      ),
      home: const _StartupScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/school-selection': (context) => const SchoolSelectionScreen(),
        '/home': (context) => const RoomHubScreen(),
      },
    );
  }
}

// 앱 시작 시 로그인 상태와 학교 정보를 확인해서 올바른 화면으로 이동
class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  @override
  void initState() {
    super.initState();
    _checkAndRoute();
  }

  Future<void> _checkAndRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final schoolInfo = prefs.getString('school_info');

    if (!mounted) return;

    if (token == null || token.isEmpty) {
      // 로그인 안 됨 → 로그인 화면
      Navigator.of(context).pushReplacementNamed('/login');
    } else if (schoolInfo == null || schoolInfo.isEmpty) {
      // 로그인은 됐지만 학교 정보 없음 → 학교 선택 화면
      Navigator.of(context).pushReplacementNamed('/school-selection');
    } else {
      // 로그인 + 학교 정보 있음 → 홈 화면 (로그인 화면 스킵)
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 라우팅 결정 중 잠깐 표시되는 로딩 화면
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
