import 'package:flutter/material.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'onboarding_screen.dart';
import 'itinerary_screen.dart';

import '../services/kakao_auth_service.dart';
import '../services/travel_plan_storage.dart';
import '../services/personality_storage.dart';

import '../models/travel_plan.dart';
import '../screens/trip/personality_test/personality_test_screen.dart';
import '../screens/trip/saved_places_screen.dart';
import '../screens/settings/notification_settings_screen.dart';
import '../screens/settings/privacy_policy_screen.dart';
import '../screens/record_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyPageScreen extends StatefulWidget {
  const MyPageScreen({super.key});

  @override
  State<MyPageScreen> createState() => _MyPageScreenState();
}

class _MyPageScreenState extends State<MyPageScreen> {
  User? user;

  String _guestNickname = '여행자';

  String get _displayNickname {
    if (user != null) {
      return user?.kakaoAccount?.profile?.nickname
          ?? '여행자';
    }

    return _guestNickname;
  }

  TravelPlan? savedPlan;

  String? personalityType;
  String? recommendedRegion;

  bool isLoading = true;

  static const Color _snobGreen =
      Color(0xFF1F4A3A);

  static const Color _snobDarkGreen =
      Color(0xFF173C2F);

  static const Color _cream =
      Color(0xFFFAFAF8);

  static const Color _lightGreen =
      Color(0xFFEAF2EC);

  final List<String> _snobMessages = [
    '오늘은 조금 천천히 걸어볼까요? 🌿',
    '유명한 곳보다, 나에게 좋은 곳.',
    '당신만의 여행을 찾아보세요 🧳',
    '사람이 적은 곳에 특별한 풍경이 있을지도 몰라요.',
    '오늘의 여행도 SNOB답게 ✨',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ============================================================
  // 전체 데이터
  // ============================================================

  Future<void> _loadData() async {
    await Future.wait([
      _loadUser(),
      _loadTravelPlan(),
      _loadPersonality(),
      _loadGuestNickname(),
    ]);

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  Future<void> _loadGuestNickname() async {
    try {
      final prefs =
          await SharedPreferences.getInstance();

      _guestNickname =
          prefs.getString('snob_guest_nickname')
              ?? '여행자';
    } catch (e) {
      debugPrint('닉네임 불러오기 실패: $e');
    }
  }

  // ============================================================
  // 사용자
  // ============================================================

  Future<void> _loadUser() async {
    user = KakaoAuthService.currentUser;
  }

  // ============================================================
  // 여행 일정
  // ============================================================

  Future<void> _loadTravelPlan() async {
    try {
      savedPlan = await TravelPlanStorage.loadTravelPlan();
    } catch (e) {
      debugPrint('여행 일정 조회 실패: $e');
    }
  }

  // ============================================================
  // 여행 성향
  // ============================================================

  Future<void> _loadPersonality() async {
    try {
      final personality =
          await PersonalityStorage.loadPersonality();

      if (personality == null) {
        personalityType = null;
        recommendedRegion = null;
        return;
      }

      personalityType = personality['personalityType'];
      recommendedRegion = personality['recommendedRegion'];
    } catch (e) {
      debugPrint('여행 성향 조회 실패: $e');
    }
  }

  // ============================================================
  // 로그아웃
  // ============================================================

  Future<void> _showLogoutDialog() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            '로그아웃할까요?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '다음에 다시 만나길 바라요 🧳',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('로그아웃'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      await _logout();
    }
  }

  Future<void> _logout() async {
    try {
      await KakaoAuthService.logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint('로그아웃 실패: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '로그아웃 중 문제가 발생했습니다.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // 성향 테스트
  // ============================================================

  Future<void> _startPersonalityTest() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PersonalityTestScreen(),
      ),
    );

    await _loadPersonality();

    if (!mounted) return;

    setState(() {});
  }

  // ============================================================
  // 현재 여행
  // ============================================================

  Future<void> _openCurrentTrip() async {
    if (savedPlan == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItineraryScreen(
          travelPlan: savedPlan!,
        ),
      ),
    );

    await _loadTravelPlan();

    if (!mounted) return;

    setState(() {});
  }

  // ============================================================
  // 여행 기록
  // ============================================================

    Future<void> _openTravelRecords() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RecordScreen(
          showBackButton: true,
        ),
      ),
    );
  }

  // ============================================================
  // 성향 상세
  // ============================================================

  void _showPersonalityInfo() {
    if (personalityType == null) {
      _startPersonalityTest();
      return;
    }

    _showMyDialog<void>(
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              24,
              12,
              24,
              28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDialogHeader(
                  context,
                  '나의 여행 성향',
                ),

                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _cream,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '나의 여행 유형',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        personalityType!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: _snobDarkGreen,
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Divider(),

                      const SizedBox(height: 18),

                      const Text(
                        '추천 여행 지역',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        recommendedRegion ?? '추천 지역 없음',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _startPersonalityTest();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _snobGreen,
                      side: const BorderSide(
                        color: _snobGreen,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '여행 성향 다시 알아보기',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // 계정 정보
  // ============================================================
  Future<void> _editGuestNickname() async {
    String draft = _guestNickname;

    final newNickname = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('닉네임 수정'),
              content: TextFormField(
                initialValue: draft,
                autofocus: true,
                maxLength: 16,
                decoration: const InputDecoration(
                  labelText: '닉네임',
                  hintText: '새로운 닉네임을 입력하세요',
                ),
                onChanged: (value) {
                  setDialogState(() {
                    draft = value;
                  });
                },
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('취소'),
                ),
                TextButton(
                  onPressed: draft.trim().isEmpty
                      ? null
                      : () {
                          Navigator.pop(
                            dialogContext,
                            draft.trim(),
                          );
                        },
                  child: const Text('저장'),
                ),
              ],
            );
          },
        );
      },
    );

    if (newNickname == null || !mounted) return;

    try {
      final prefs =
          await SharedPreferences.getInstance();

      final saved = await prefs.setString(
        'snob_guest_nickname',
        newNickname,
      );

      if (!saved) {
        throw StateError('닉네임 저장 실패');
      }

      if (!mounted) return;

      setState(() {
        _guestNickname = newNickname;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('닉네임 저장에 실패했습니다.'),
        ),
      );
    }
  }
  
  Future<void> _showAccountInfo() async {
    final action = await _showMyDialog<String>(
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              24,
              12,
              24,
              28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDialogHeader(
                  sheetContext,
                  '계정 정보',
                ),

                const SizedBox(height: 24),

                InkWell(
                  onTap: user == null
                      ? () => Navigator.pop(
                            sheetContext,
                            'nickname',
                          )
                      : null,
                  child: _buildInfoRow(
                    icon: Icons.person_outline,
                    title: '닉네임',
                    value: _displayNickname,
                  ),
                ),

                const Divider(
                  height: 1,
                  color: Color(0xFFE3EAE5),
                ),

                InkWell(
                  onTap: user == null
                      ? () => Navigator.pop(
                            sheetContext,
                            'login',
                          )
                      : null,
                  child: _buildInfoRow(
                    icon: Icons.login_rounded,
                    title: '로그인',
                    value: user != null
                        ? '카카오'
                        : '비로그인 · 로그인하기',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;

    if (action == 'nickname') {
      await _editGuestNickname();

      if (mounted) {
        _showAccountInfo();
      }
    } else if (action == 'login') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const OnboardingScreen(
            startAtLogin: true,
          ),
        ),
      );

      if (!mounted) return;

      await _loadData();
    }
  }

  // ============================================================
  // 회원 탈퇴
  // ============================================================

  Future<void> _showDeleteAccountDialog() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            '정말 탈퇴할까요?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            '카카오 계정과 SNOB의 연결이 해제됩니다.\n'
            '저장된 여행 정보도 삭제할 수 있어요.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                '탈퇴하기',
                style: TextStyle(
                  color: Colors.red.shade400,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await _deleteAccount();
    }
  }

  Future<void> _deleteAccount() async {
    try {
      await UserApi.instance.unlink();

      await TravelPlanStorage.deleteTravelPlan();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint('회원 탈퇴 실패: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '회원 탈퇴 중 문제가 발생했습니다.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // 화면
  // ============================================================  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop =
                      constraints.maxWidth >= 900;

                  return SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal:
                          isDesktop ? 32 : 20,
                      vertical:
                          isDesktop ? 40 : 24,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 1180,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '마이페이지',
                              style: TextStyle(
                                fontSize:
                                    isDesktop ? 36 : 28,
                                fontWeight:
                                    FontWeight.w800,
                              ),
                            ),

                            const SizedBox(height: 32),

                            if (isDesktop)
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 280,
                                    child:
                                        _buildAccountPanel(),
                                  ),

                                  const SizedBox(width: 48),

                                  Expanded(
                                    child:
                                        _buildTravelPanel(),
                                  ),
                                ],
                              )
                            else ...[
                              _buildAccountPanel(),

                              const SizedBox(height: 32),

                              _buildTravelPanel(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  // ============================================================
  // 프로필 및 계정 관리
  // ============================================================

  Widget _buildAccountPanel() {
    final profileImage =
        user?.kakaoAccount?.profile?.profileImageUrl;

    final hasImage =
        profileImage != null &&
        profileImage.isNotEmpty;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(8),
            border: Border.all(
              color: const Color(0xFFE3EAE5),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                                    const CircleAvatar(
                    radius: 32,
                    backgroundColor: Color(0xFFEAF0E7),
                    child: CustomPaint(
                      size: Size(44, 44),
                      painter: _SnobLeafPainter(),
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_displayNickname}님',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight:
                                FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          user == null
                              ? '비로그인 상태'
                              : '카카오 로그인',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF69736C),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              OutlinedButton(
                onPressed: _showAccountInfo,
                child: const Text('계정 정보'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        const Text(
          '설정',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 12),

        _buildMenuItem(
          icon: Icons.notifications_none,
          title: '알림 설정',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const NotificationSettingsScreen(),
              ),
            );
          },
        ),

        _buildMenuItem(
          icon: Icons.description_outlined,
          title: '개인정보처리방침',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const PrivacyPolicyScreen(),
              ),
            );
          },
        ),

        if (user != null) ...[
          _buildMenuItem(
            icon: Icons.logout,
            title: '로그아웃',
            onTap: _showLogoutDialog,
          ),

          const SizedBox(height: 16),

          TextButton(
            onPressed: _showDeleteAccountDialog,
            style: TextButton.styleFrom(
              foregroundColor: Colors.red.shade400,
            ),
            child: const Text(
              '회원 탈퇴',
            ),
          ),
        ],
      ],
    );
  }

  // ============================================================
  // 나의 여행
  // ============================================================

  Widget _buildTravelPanel() {
    final plan = savedPlan;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        const Text(
          '나의 여행',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 16),

        _buildMenuItem(
          icon: Icons.luggage_outlined,
          title: '현재 진행 중인 여행',
          description: plan == null
              ? '새로운 여행 시작하기'
              : '${plan.regionName} · '
                '${plan.days.length}일 · '
                '${plan.totalSpotCount}곳',
          onTap: plan == null
              ? _startPersonalityTest
              : _openCurrentTrip,
        ),

        _buildMenuItem(
          icon: Icons.favorite_border,
          title: '저장한 여행지',
          description:
              '저장한 장소 확인하기',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const SavedPlacesScreen(),
              ),
            );
          },
        ),

        _buildMenuItem(
          icon: Icons.photo_library_outlined,
          title: '나의 여행 기록',
          description:
              '지난 여행의 사진과 기록 보기',
          onTap: _openTravelRecords,
        ),

        const SizedBox(height: 32),

        const Text(
          '나의 여행 성향',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 18),

        Material(
          color: _lightGreen,
          borderRadius:
              BorderRadius.circular(8),
          child: InkWell(
            borderRadius:
                BorderRadius.circular(8),
            onTap: _showPersonalityInfo,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  const Icon(
                    Icons.psychology_outlined,
                    color: _snobGreen,
                    size: 34,
                  ),

                  const SizedBox(width: 18),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          personalityType ??
                              '나의 여행 성향 알아보기',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight:
                                FontWeight.w700,
                            color: _snobGreen,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          recommendedRegion == null
                              ? '성향 테스트를 시작해 보세요.'
                              : '추천 지역 · $recommendedRegion',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF69736C),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Icon(
                    Icons.chevron_right,
                    color: _snobGreen,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 공통 메뉴 항목
  // ============================================================

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? description,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        ListTile(
          contentPadding:
              const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 10,
          ),
          leading: Icon(
            icon,
            size: 24,
            color: _snobGreen,
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: description == null
              ? null
              : Padding(
                  padding:
                      const EdgeInsets.only(
                    top: 6,
                  ),
                  child: Text(description),
                ),
          trailing: const Icon(
            Icons.chevron_right,
            color: Colors.grey,
          ),
          onTap: onTap,
        ),

        const Divider(height: 1),
      ],
    );
  }

  // ============================================================
  // Bottom Sheet handle
  // ============================================================

  Future<T?> _showMyDialog<T>({
    required WidgetBuilder builder,
  }) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: builder(dialogContext),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogHeader(
    BuildContext dialogContext,
    String title,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        IconButton(
          onPressed: () =>
              Navigator.pop(dialogContext),
          icon: const Icon(Icons.close),
          tooltip: '닫기',
        ),
      ],
    );
  }

  // ============================================================
  // Account row
  // ============================================================

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 4,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color: _snobGreen,
          ),

          const SizedBox(width: 14),

          Expanded(
            flex: 2,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: user == null
                    ? _snobGreen
                    : const Color(0xFF69736C),
              ),
            ),
          ),

          if (user == null) ...[
            const SizedBox(width: 8),

            const Icon(
              Icons.chevron_right,
              size: 20,
              color: _snobGreen,
            ),
          ],
        ],
      ),
    );
  }
}

class _SnobLeafPainter extends CustomPainter {
  const _SnobLeafPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    canvas.scale(
      size.width / 36,
      size.height / 36,
    );

    final paint = Paint()
      ..color = const Color(0xFF64836F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final stem = Path()
      ..moveTo(18, 31)
      ..quadraticBezierTo(17, 23, 18, 17);

    final leftLeaf = Path()
      ..moveTo(18, 23)
      ..cubicTo(8, 23, 4, 16, 5, 9)
      ..cubicTo(13, 9, 18, 14, 18, 23);

    final rightLeaf = Path()
      ..moveTo(18, 18)
      ..cubicTo(17, 9, 24, 4, 32, 5)
      ..cubicTo(32, 13, 26, 18, 18, 18);

    canvas.drawPath(stem, paint);
    canvas.drawPath(leftLeaf, paint);
    canvas.drawPath(rightLeaf, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _SnobLeafPainter oldDelegate,
  ) => false;
}
