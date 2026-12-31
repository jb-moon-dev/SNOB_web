
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

class KakaoAuthService {
  // ============================================================
  // 웹 카카오 로그인
  //
  // 흐름:
  // Flutter Web
  //   ↓
  // Kakao OAuth authorize
  //   ↓
  // authorization code
  //   ↓
  // Vercel Backend
  //   ↓
  // Kakao REST API
  //   ↓
  // kakaoUser
  // ============================================================

  static User? _currentUser;

  static User? get currentUser => _currentUser;

  static Future<User?> login(BuildContext context) async {
    try {
      const redirectUri =
          'https://jb-moon-dev.github.io/SNOB_web/';

      final uri = Uri.base;

      // ==========================================================
      // 카카오에서 돌아온 authorization code 확인
      // ==========================================================

      final code = uri.queryParameters['code'];

      // ==========================================================
      // 아직 authorization code가 없다면
      // 카카오 로그인 페이지로 이동
      // ==========================================================

      if (code == null || code.isEmpty) {
        await AuthCodeClient.instance.authorize(
          redirectUri: redirectUri,
        );

        return null;
      }

      // ==========================================================
      // Vercel 백엔드에 authorization code 전달
      // ==========================================================

      final response = await http.post(
        Uri.parse(
          'https://snob-backend.vercel.app/api/kakao-login',
        ),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'code': code,
        }),
      );

      if (response.statusCode != 200) {
        return null;
      }

      // ==========================================================
      // JSON 파싱
      // ==========================================================

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (data['success'] != true) {
        return null;
      }

      // ==========================================================
      // 백엔드에서 받은 카카오 사용자 정보
      // ==========================================================

      final kakaoUser =
          data['kakaoUser'] as Map<String, dynamic>?;

      if (kakaoUser == null) {
        return null;
      }

      // ==========================================================
      // Kakao SDK User 객체로 변환
      // ==========================================================

      final User user = User.fromJson(kakaoUser);

      _currentUser = user;

      return user;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 로그인 상태 확인
  //
  // 현재 웹 로그인은 authorization code를 백엔드에서
  // 처리하는 구조이므로 Flutter SDK의 TokenManager를
  // 이용한 기존 앱 로그인 방식은 사용하지 않는다.
  // ============================================================

  static Future<bool> checkToken() async {
    return _currentUser != null;
  }

  // ============================================================
  // 로그아웃
  //
  // 현재 웹 로그인은 백엔드에서 authorization code를
  // 처리하는 구조이므로 Flutter SDK logout()을 사용하지 않는다.
  // ============================================================

  static Future<void> logout() async {
    _currentUser = null;
  }
}
