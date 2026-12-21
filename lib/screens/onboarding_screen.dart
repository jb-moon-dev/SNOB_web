import 'package:flutter/material.dart';

import '../services/kakao_auth_service.dart';
import '../widgets/bottom_navigation.dart';

import '../widgets/snob_logo.dart';

class OnboardingScreen extends StatefulWidget {
  final bool startAtLogin;

  const OnboardingScreen({
    super.key,
    this.startAtLogin = false,
  });

  @override
  State<OnboardingScreen> createState() =>
      _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool isLoading = false;

  late final PageController _pageController;

  late int currentPage;

  final int totalPages = 5;

  static const Color snobGreen =
      Color(0xFF21624B);

  static const Color snobDarkGreen =
      Color(0xFF164B39);

  static const Color snobLightGreen =
      Color(0xFFE8F2EC);

  static const Color pageBackground =
      Color(0xFFFAFAF8);

  static const Color primaryText =
      Color(0xFF183A2E);

  static const Color secondaryText =
      Color(0xFF5F6F68);

  static const Color mutedText =
      Color(0xFF8A9691);

  @override
  void initState() {
    super.initState();

    currentPage =
        widget.startAtLogin ? totalPages - 1 : 0;

    _pageController = PageController(
      initialPage: currentPage,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ============================================================
  // 카카오 로그인
  // 기존 로그인 로직 그대로 유지
  // ============================================================
    void _finishLogin() {
    if (widget.startAtLogin &&
        Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const BottomNavigation(),
      ),
    );
  }
  
  Future<void> kakaoLogin() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    print("카카오 버튼 클릭");

    final user =
        await KakaoAuthService.login(context);

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    if (user != null) {
      print(
        "카카오 로그인 성공 (사용자 ID: ${user.id})",
      );

      _finishLogin();
    } else {
      print("카카오 로그인 실패");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "카카오 로그인에 실패했습니다.",
          ),
        ),
      );
    }
  }

  // ============================================================
  // 다음 페이지
  // ============================================================

  void nextPage() {
    if (currentPage < totalPages - 1) {
      _pageController.nextPage(
        duration:
            const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  // ============================================================
  // 건너뛰기
  // ============================================================

  void skipOnboarding() {
    _pageController.animateToPage(
      totalPages - 1,
      duration:
          const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            SnobWebHeader(
              onHome: () {
                if (isLoading) return;

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const BottomNavigation(),
                  ),
                  (route) => false,
                );
              },
              actions: [
                if (currentPage < totalPages - 1)
                  TextButton(
                    onPressed: skipOnboarding,
                    child: const Text('건너뛰기'),
                  ),
              ],
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    currentPage = index;
                  });
                },
                children: [
                  _buildIntroPage(),
                  _buildIndexPage(),
                  _buildPersonalityPage(),
                  _buildGuidePage(),
                  _buildLoginPage(),
                ],
              ),
            ),

            if (currentPage < totalPages - 1)
              _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 반응형 공통 레이아웃
  // ============================================================

  Widget _buildResponsivePage({
    required Widget content,
    required Widget visual,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop =
            constraints.maxWidth >= 900;

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 1180,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 20,
                    vertical: 32,
                  ),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.center,
                          children: [
                            Expanded(child: content),
                            const SizedBox(width: 64),
                            Expanded(child: visual),
                          ],
                        )
                      : Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            content,
                            const SizedBox(height: 28),
                            visual,
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeading(
    String title,
    String description,
  ) {
    final bool isDesktop =
        MediaQuery.of(context).size.width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: isDesktop ? 40 : 28,
            fontWeight: FontWeight.w800,
            color: primaryText,
            letterSpacing: -1.2,
            height: 1.25,
          ),
        ),

        const SizedBox(height: 20),

        Text(
          description,
          style: const TextStyle(
            fontSize: 16,
            height: 1.7,
            color: secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _buildTravelImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.asset(
          'assets/home_hero.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  // ============================================================
  // 1. SNOB 소개
  // ============================================================

  Widget _buildIntroPage() {
    return _buildResponsivePage(
      content: _buildHeading(
        '모두의 여행에서,\n오직 나만의 여행으로',
        '사람들이 몰리는 유명 관광지만이 아닌 '
        '나에게 맞는 새로운 여행지를 찾아보세요.',
      ),
      visual: _buildTravelImage(),
    );
  }

  // ============================================================
  // 공통 정보 목록
  // ============================================================

  Widget _buildDetailRow(
    String title,
    String description,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 20,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE3EAE5),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: snobGreen,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            description,
            style: const TextStyle(
              fontSize: 15,
              color: secondaryText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 2. SNOB 지수 소개
  // ============================================================

  Widget _buildIndexPage() {
    return _buildResponsivePage(
      content: _buildHeading(
        '혼잡도를 넘어,\n새로운 여행의 기준',
        '덜 붐비는 여행지일수록 더 높은 SNOB 지수를 받아요. '
        '관광지의 여유로운 정도를 확인해 보세요.',
      ),
      visual: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SNOB 지수 예시',
            style: TextStyle(
              fontSize: 15,
              color: secondaryText,
            ),
          ),
          _buildDetailRow(
            'SNOB 92',
            '여유롭게 여행하기 좋은 곳',
          ),
          _buildDetailRow(
            'SNOB 76',
            '비교적 여유로운 관광지',
          ),
          _buildDetailRow(
            'SNOB 43',
            '많은 사람들이 방문하는 곳',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 3. 여행 성향 소개
  // ============================================================

  Widget _buildPersonalityPage() {
    return _buildResponsivePage(
      content: _buildHeading(
        '나만의 여행 성향을\n발견해 보세요',
        '3가지 여행 성향을 조합한 27가지 여행 유형 중 '
        '나에게 맞는 유형을 찾아보세요.',
      ),
      visual: Column(
        children: [
          _buildDetailRow(
            '도시 ↔ 자연',
            '도시의 활기찬 분위기부터 자연 속의 여유까지',
          ),
          _buildDetailRow(
            '유명 ↔ 숨은',
            '많이 알려진 명소부터 나만 알고 싶은 장소까지',
          ),
          _buildDetailRow(
            '활동 ↔ 힐링',
            '새로운 경험과 활동부터 느긋한 휴식까지',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 4. 이용 방법
  // ============================================================

  Widget _buildGuidePage() {
    return _buildResponsivePage(
      content: _buildHeading(
        '여행의 시작부터\n기록하는 순간까지',
        'SNOB과 함께 나에게 맞는 여행지를 발견하고 '
        '나만의 여행 일정을 만들어 보세요.',
      ),
      visual: Column(
        children: [
          _buildDetailRow(
            '01. 여행 성향 테스트',
            '나의 여행 성향을 알아봐요.',
          ),
          _buildDetailRow(
            '02. 여행 유형 확인',
            '나에게 맞는 여행 유형을 확인해요.',
          ),
          _buildDetailRow(
            '03. 여행지 추천',
            '나의 성향과 SNOB 지수를 고려한 여행지를 추천받아요.',
          ),
          _buildDetailRow(
            '04. 여행 기록',
            '다녀온 여행을 기록하고 추억을 남겨요.',
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 5. 로그인
  // ============================================================

  Widget _buildLoginPage() {
    return _buildResponsivePage(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeading(
            '나만의 여행을\n시작해 보세요.',
            'SNOB과 함께 새로운 여행을 만들어 보세요.',
          ),

          const SizedBox(height: 32),

          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed:
                        isLoading ? null : kakaoLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFFFEE500),
                      foregroundColor:
                          const Color(0xFF191919),
                      elevation: 0,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(8),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF191919),
                            ),
                          )
                        : const Text(
                            '카카오로 시작하기',
                          ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed:
                        isLoading ? null : _finishLogin,
                    child: const Text(
                      '로그인 없이 시작하기',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      visual: _buildTravelImage(),
    );
  }

  // ============================================================
  // 하단 페이지 이동
  // ============================================================

  Widget _buildBottomBar() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE3EAE5),
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1180,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            child: Row(
              children: [
                if (currentPage > 0)
                  IconButton(
                    onPressed: () {
                      _pageController.previousPage(
                        duration:
                            const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                    ),
                  ),

                Text(
                  '${currentPage + 1} / ${totalPages - 1}',
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 14,
                  ),
                ),

                const Spacer(),

                ElevatedButton(
                  onPressed: nextPage,
                  child: Text(
                    currentPage == totalPages - 2
                        ? 'SNOB 시작하기'
                        : '다음',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
