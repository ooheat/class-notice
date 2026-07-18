# 학급 알리미 (class_notice)

## 한 줄 소개
학교·학급 공지, 숙제, 질문을 한 앱에서 빠르게 확인할 수 있는 학급 커뮤니티 앱입니다.

## 만든 이유
[여기는 내가 직접 채움]

## 주요 기능
- 회원가입/로그인: 아이디·비밀번호로 로그인하고, 회원가입 때 이메일 인증 코드를 확인합니다.
- 학교 선택: 학교급(초/중/고), 지역, 학교, 학년을 순서대로 고른 뒤 저장합니다.
- 방 기능: 방 만들기, 방 입장, 방 비밀번호 확인, 방 나가기 기능을 제공합니다.
- 초대 링크: 방 안에서 초대 링크를 복사해 친구에게 보낼 수 있고, 링크는 1주일 동안 유효합니다.
- 자동 이동: 이미 선택한 학교/입장한 방 정보가 있으면 앱 시작 시 해당 화면으로 바로 이동합니다.

## 사용 기술
- 앱: Flutter (Dart)
- 서버: Azure Functions (Node.js)
- 데이터 저장: Azure Cosmos DB
- 인증/보안: JWT, bcryptjs, 이메일 인증(SendGrid)
- 기타: SharedPreferences(로그인/방 정보 저장), app_links(앱 딥링크 연결), NEIS Open API(학교 검색)

## 배포 링크
- 웹 UI 공개 링크: https://class-notice-53713.web.app
- 앱 스토어 배포 링크: 아직 없음 (추후 App Store / Google Play 등록 예정)
- 백엔드 서버: https://class-notice-api-h7emeegnhsc0b8dx.eastasia-01.azurewebsites.net
