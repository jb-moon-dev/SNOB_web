import 'package:flutter/material.dart';

import '../course/result_screen.dart';
import 'personality_test_screen.dart';

import '../../../services/tourism_api_service.dart';
import '../../../widgets/tourism_image.dart';

import '../../../snob/tourism_spot.dart';
import '../../../widgets/snob_logo.dart';
import 'dart:ui' show PointerDeviceKind;
import '../../../widgets/bottom_navigation.dart';


class ResultScreen extends StatelessWidget {
  // ============================================================
  // 심리테스트 결과 유형
  // ============================================================

  final String personalityType;

  // ============================================================
  // 추천 지역
  // ============================================================

  final String recommendedRegion;

  // ============================================================
  // SNOB Web 디자인 색상
  // ============================================================

  static const Color snobGreen =
      Color(0xFF1F4A3A);

  static const Color backgroundColor =
      Color(0xFFFAFAF8);

  static const Color textColor =
      Color(0xFF111612);

  const ResultScreen({
    super.key,
    required this.personalityType,
    required this.recommendedRegion,
  });

  // ============================================================
  // 추천 지역의 관광지 목록 가져오기
  //
  // 기존 API 연결 그대로 사용
  // ============================================================

  Future<List<TourismSpot>>
      _loadRecommendedSpots() async {
    try {
      final region =
          recommendedRegion.trim();

      if (region.isEmpty) {
        return [];
      }

      // ----------------------------------------------------------
      // 1. TourAPI 시도 목록
      // ----------------------------------------------------------

      final regions =
          await TourismApiService.getRegions();

      Map<String, String>? matchedRegion;

      for (final item in regions) {
        final name =
            item['name']?.trim() ?? '';

        if (name.isEmpty) {
          continue;
        }

        if (region.startsWith(name)) {
          matchedRegion = item;
          break;
        }
      }

      if (matchedRegion == null) {
        debugPrint(
          '추천 관광지 조회 실패: 시도 매칭 실패 → $region',
        );

        return [];
      }

      final regionCode =
          matchedRegion['code']?.trim() ?? '';

      final sidoName =
          matchedRegion['name']?.trim() ?? '';

      if (regionCode.isEmpty ||
          sidoName.isEmpty) {
        return [];
      }

      // ----------------------------------------------------------
      // 2. 시군구 목록
      // ----------------------------------------------------------

      final sigungus =
          await TourismApiService.getSigungus(
        regionCode,
      );

      Map<String, String>? matchedSigungu;

      for (final item in sigungus) {
        final sigunguName =
            item['name']?.trim() ?? '';

        if (sigunguName.isEmpty) {
          continue;
        }

        final fullName =
            '$sidoName $sigunguName';

        if (fullName == region) {
          matchedSigungu = item;
          break;
        }
      }

      if (matchedSigungu == null) {
        debugPrint(
          '추천 관광지 조회 실패: 시군구 매칭 실패 → $region',
        );

        return [];
      }

      final sigunguCode =
          matchedSigungu['code']?.trim() ?? '';

      final sigunguName =
          matchedSigungu['name']?.trim() ?? '';

      if (sigunguCode.isEmpty ||
          sigunguName.isEmpty) {
        return [];
      }

      // ----------------------------------------------------------
      // 3. 기존 관광지 API
      // ----------------------------------------------------------

      final spots =
          await TourismApiService
              .getTourismSpotsByLegalDong(
        regionCode,
        sigunguCode,
        region,
      );

      // ----------------------------------------------------------
      // 4. contentId가 있는 관광지만 사용
      //
      // 기존 대표 관광지 선택 조건과 동일
      // ----------------------------------------------------------

      final validSpots =
          spots.where(
        (spot) =>
            spot.contentId
                .trim()
                .isNotEmpty,
      ).toList();

      debugPrint(
        '추천 관광지 ${validSpots.length}개 조회 → $region',
      );

      return validSpots;
    } catch (e, stackTrace) {
      debugPrint(
        '추천 관광지 조회 오류: $e',
      );

      debugPrint(
        stackTrace.toString(),
      );

      return [];
    }
  }

  // ============================================================
  // 대표 관광지
  //
  // 기존 로직과 동일하게 첫 번째 contentId 관광지를 사용
  // ============================================================

  Future<TourismSpot?>
      _loadRepresentativeSpot() async {
    final spots =
        await _loadRecommendedSpots();

    if (spots.isEmpty) {
      return null;
    }

    final spot = spots.first;

    debugPrint(
      '========================================',
    );
    debugPrint('대표 관광지 선택');
    debugPrint(
      '지역: $recommendedRegion',
    );
    debugPrint(
      '관광지: ${spot.title}',
    );
    debugPrint(
      'contentId: ${spot.contentId}',
    );
    debugPrint(
      '========================================',
    );

    return spot;
  }

  // ============================================================
  // 홈으로 이동
  // ============================================================

  void _goHome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const BottomNavigation(),
      ),
      (route) => false,
    );
  }

  // ============================================================
  // 성향 테스트 다시 하기
  // ============================================================

  void _restartTest(
    BuildContext context,
  ) {
    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            const PersonalityTestScreen(),
      ),
    );
  }

  // ============================================================
  // 코스 추천
  //
  // 기존 연결 그대로 유지
  // ============================================================

  void _goToCourseRecommendation(
    BuildContext context,
  ) {
    final region =
        recommendedRegion.trim();

    if (region.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            '추천 지역을 확인할 수 없습니다.',
          ),
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CourseResultScreen(
          regionName: region,
        ),
      ),
    );
  }

  // ============================================================
  // 웹 헤더
  // ============================================================

  Widget _buildHeader(BuildContext context) {
    return SnobWebHeader(
      onHome: () => _goHome(context),
      actions: const [
        Text(
          '나의 여행 성향',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 성향 및 추천 지역 정보
  // ============================================================

  Widget _buildResultInfo(
    BuildContext context,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '나의 여행자 유형',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF69736C),
          ),
        ),

        const SizedBox(height: 12),

        Text(
          personalityType,
          style: TextStyle(
            fontSize: isDesktop ? 38 : 28,
            fontWeight: FontWeight.w800,
            color: textColor,
            height: 1.25,
            letterSpacing: -1,
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          '당신의 여행 성향을 바탕으로 '
          'SNOB가 잘 어울리는 여행 지역을 추천했어요.',
          style: TextStyle(
            fontSize: 15,
            color: Color(0xFF69736C),
            height: 1.6,
          ),
        ),

        const SizedBox(height: 28),

        const Divider(),

        const SizedBox(height: 28),

        const Text(
          '당신에게 추천하는 여행 지역',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF69736C),
          ),
        ),

        const SizedBox(height: 10),

        Text(
          recommendedRegion,
          style: TextStyle(
            fontSize: isDesktop ? 40 : 30,
            fontWeight: FontWeight.w800,
            color: snobGreen,
            letterSpacing: -1,
          ),
        ),

        const SizedBox(height: 28),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(
              onPressed: recommendedRegion
                      .trim()
                      .isEmpty
                  ? null
                  : () {
                      _goToCourseRecommendation(
                        context,
                      );
                    },
              child: const Text(
                '이 지역으로 여행 계획하기',
              ),
            ),

            OutlinedButton(
              onPressed: () {
                _restartTest(context);
              },
              child: const Text(
                '다시 테스트하기',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // 추천 지역 대표 이미지
  // ============================================================

  Widget _buildRegionImage(
    bool isDesktop,
  ) {
    final double imageHeight =
        isDesktop ? 380 : 250;

    return FutureBuilder<TourismSpot?>(
      future: _loadRepresentativeSpot(),
      builder: (context, snapshot) {
        final spot = snapshot.data;

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(10),
              child: SizedBox(
                width: double.infinity,
                height: imageHeight,
                child: snapshot.connectionState ==
                        ConnectionState.waiting
                    ? const Center(
                        child:
                            CircularProgressIndicator(),
                      )
                    : spot == null
                        ? const ColoredBox(
                            color: Color(0xFFE8EDE8),
                            child: Center(
                              child: Text(
                                '대표 이미지가 없습니다.',
                              ),
                            ),
                          )
                        : TourismImage(
                            contentId: spot.contentId,
                            width: double.infinity,
                            height: imageHeight,
                            fit: BoxFit.cover,
                          ),
              ),
            ),

            if (spot != null) ...[
              const SizedBox(height: 12),

              Text(
                spot.title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF69736C),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // ============================================================
  // 관광지 카드
  // ============================================================

  Widget _buildSpotCard(
    TourismSpot spot,
    bool isDesktop,
  ) {
    return SizedBox(
      width: isDesktop ? 270 : 240,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                BorderRadius.circular(8),
            child: SizedBox(
              width: double.infinity,
              height: 180,
              child: TourismImage(
                contentId: spot.contentId,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            spot.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            recommendedRegion,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF69736C),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 추천 관광지 목록
  // ============================================================

  Widget _buildRecommendedSpots(
    bool isDesktop,
  ) {
    return FutureBuilder<List<TourismSpot>>(
      future: _loadRecommendedSpots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const SizedBox(
            height: 220,
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final spots = snapshot.data ?? [];

        if (spots.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 32,
            ),
            child: Text(
              '추천 관광지를 불러오지 못했어요.',
              style: TextStyle(
                color: Color(0xFF69736C),
              ),
            ),
          );
        }

        return SizedBox(
          height: 290,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: spots.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: 20),
              itemBuilder: (context, index) {
                return _buildSpotCard(
                  spots[index],
                  isDesktop,
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // 전체 반응형 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _goHome(context);
        }
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),

              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isDesktop =
                        constraints.maxWidth >= 900;

                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal:
                            isDesktop ? 32 : 20,
                        vertical:
                            isDesktop ? 48 : 28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth: 1200,
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .stretch,
                            children: [
                              if (isDesktop)
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .center,
                                  children: [
                                    Expanded(
                                      child:
                                          _buildResultInfo(
                                        context,
                                        true,
                                      ),
                                    ),

                                    const SizedBox(
                                      width: 64,
                                    ),

                                    Expanded(
                                      child:
                                          _buildRegionImage(
                                        true,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                _buildResultInfo(
                                  context,
                                  false,
                                ),

                                const SizedBox(
                                  height: 28,
                                ),

                                _buildRegionImage(
                                  false,
                                ),
                              ],

                              const SizedBox(height: 48),

                              const Divider(),

                              const SizedBox(height: 32),

                              Text(
                                '추천 관광지',
                                style: TextStyle(
                                  fontSize:
                                      isDesktop ? 28 : 24,
                                  fontWeight:
                                      FontWeight.w800,
                                  color: textColor,
                                ),
                              ),

                              const SizedBox(height: 8),

                              const Text(
                                '추천 지역에서 만나볼 수 있는 관광지를 확인해 보세요.',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Color(
                                    0xFF69736C,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 24),

                              _buildRecommendedSpots(
                                isDesktop,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
