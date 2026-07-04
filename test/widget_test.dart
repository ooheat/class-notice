import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:class_notice/main.dart';

void main() {
  testWidgets('로그인 화면에 "학급 알리미" 제목이 보인다', (WidgetTester tester) async {
    await tester.pumpWidget(const ClassNoticeApp());

    expect(find.text('학급 알리미'), findsOneWidget);
  });

  testWidgets('로그인 화면에 아이디·비밀번호 입력칸이 있다', (WidgetTester tester) async {
    await tester.pumpWidget(const ClassNoticeApp());

    expect(find.widgetWithText(TextField, '아이디'), findsOneWidget);
    expect(find.widgetWithText(TextField, '비밀번호'), findsOneWidget);
  });
}

