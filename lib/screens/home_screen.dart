import 'package:flutter/material.dart';

import 'trip/personality_test/personality_test_screen.dart';
import 'trip/course/result_screen.dart';

import '../models/travel_plan.dart';
import '../services/travel_plan_storage.dart';
import '../services/trip_record_storage.dart';
import '../screens/record_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenRecords;

  const HomeScreen({
    super.key,
    this.onOpenRecords,
  });

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  TravelPlan? savedPlan;
  List<TravelPlan> savedPlans = [];

  bool isLoading = true;

  // ============================================================
  // SNOB Web Color
  // ============================================================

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
      Color(0xFF64736C);

  static const Color mutedText =
      Color(0xFF8A9691);

  static const Color cardBorder =
      Color(0xFFE3EAE5);

  @override
  void initState() {
    super.initState();

    _loadTravelPlan();
  }

  // ============================================================
  // 저장된 여행 일정 불러오기
  // ============================================================

  Future<void> _loadTravelPlan() async {
    final plans =
        await TravelPlanStorage.loadTravelPlans();

    if (!mounted) return;

    setState(() {
      savedPlans = plans.where(
        (plan) => plan.totalSpotCount > 0,
      ).toList();

      savedPlan = savedPlans.isEmpty
          ? null
          : savedPlans.first;

      isLoading = false;
    });
  }
  void _selectSavedPlan(int index) {
    if (index < 0 ||
        index >= savedPlans.length) {
      return;
    }

    setState(() {
      savedPlan = savedPlans[index];
    });
  }

  // ============================================================
  // 일정 화면 열기
  // ============================================================

  Future<void> _openItinerary() async {
    if (savedPlan == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CourseResultScreen(
          regionName: savedPlan!.regionName,
          existingPlan: savedPlan!,
        ),
      ),
    );

    await _loadTravelPlan();
  }

  // ============================================================
  // 여행 완료 → 날짜 선택 → 기록으로 저장
  // ============================================================

  Future<void> _completeTravel() async {
    if (savedPlan == null) return;

    final plan = savedPlan!;

    final selectedRange =
        await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(
        start: DateTime.now(),
        end: DateTime.now(),
      ),
      helpText: '여행 기간을 선택해주세요',
      cancelText: '취소',
      confirmText: '완료',
    );

    if (selectedRange == null) {
      return;
    }

    final visitedPlaces = <String>[];
    final visitedPlacesByDay = <String, List<String>>{};

    for (final day in plan.days) {
      visitedPlacesByDay[day.day.toString()] = [];

      for (final spot in day.spots) {
        visitedPlaces.add(spot.name);

        visitedPlacesByDay[day.day.toString()]!
            .add(spot.name);
      }
    }

    try {
      final record = TripRecord(
        regionName: plan.regionName,
        startDate: selectedRange.start,
        endDate: selectedRange.end,
        diary: '',
        photoPaths: [],
        visitedPlaces: visitedPlaces,
        visitedPlacesByDay: visitedPlacesByDay,
      );

      await TripRecordStorage.saveRecord(record);

      await TravelPlanStorage.deleteTravelPlan(
        planId: plan.id,
      );

      await _loadTravelPlan();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '여행이 완료되었어요 ✨ 기록 탭에서 확인해보세요.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        '여행 완료 처리 실패: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '여행 완료 처리 중 문제가 발생했어요.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // 여행 일정 삭제
  // ============================================================

  Future<void> _deleteTravelPlan() async {
    final plan = savedPlan;

    if (plan == null) return;
    
    final shouldDelete =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFFFAFAF8),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox(
            width: 360,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '여행 일정을 삭제할까요?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF303832),
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: '닫기',
                        onPressed: () =>
                            Navigator.pop(context, false),
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: Color(0xFF69736C),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    '저장된 여행 일정이 삭제됩니다.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF69736C),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.end,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          fixedSize: const Size(88, 44),
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.transparent,
                          foregroundColor:
                              const Color(0xFF69736C),
                          overlayColor:
                              const Color(0xFF69736C),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () =>
                            Navigator.pop(context, false),
                        child: const Text('취소'),
                      ),

                      const SizedBox(width: 8),

                      FilledButton(
                        style: FilledButton.styleFrom(
                          fixedSize: const Size(88, 44),
                          padding: EdgeInsets.zero,
                          backgroundColor:
                              const Color(0xFFF5E7E7),
                          foregroundColor:
                              const Color(0xFFAB4747),
                          elevation: 0,
                          side: BorderSide.none,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () =>
                            Navigator.pop(context, true),
                        child: const Text('삭제'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    await TravelPlanStorage.deleteTravelPlan(
      planId: plan.id,
    );

    await _loadTravelPlan();

    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '여행 일정이 삭제됐어요.',
        ),
      ),
    );
  }

  // ============================================================
  // 새 여행 만들기
  // ============================================================

  void _startPersonalityTest() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const PersonalityTestScreen(),
      ),
    ).then((_) {
      _loadTravelPlan();
    });
  }

  // ============================================================
  // 여행 기록 화면
  // ============================================================

  void _openRecordScreen() {
    if (widget.onOpenRecords != null) {
      widget.onOpenRecords!();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RecordScreen(
          showBackButton: true,
        ),
      ),
    );
  }

  // ============================================================
  // Hero 영역
  // ============================================================

  Widget _buildHero(
    bool isDesktop,
    bool isTablet,
  ) {
    final textContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          '나에게 맞는 여행을\n찾아보세요.',
          style: TextStyle(
            fontSize: isDesktop ? 44 : 32,
            fontWeight: FontWeight.w800,
            color: primaryText,
            height: 1.25,
            letterSpacing: -1.5,
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          '덜 붐비는 여행지에서\n'
          '나만의 새로운 여정을 시작하세요.',
          style: TextStyle(
            fontSize: 16,
            color: secondaryText,
            height: 1.7,
          ),
        ),

        const SizedBox(height: 28),

        FilledButton.icon(
          onPressed: _startPersonalityTest,
          style: FilledButton.styleFrom(
            backgroundColor: snobGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 18,
            ),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(
            Icons.arrow_forward,
            size: 18,
          ),
          label: const Text(
            '새로운 여행 계획하기',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final imageContent = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: double.infinity,
        height: isDesktop ? 390 : 240,
        child: Image.asset(
          'assets/home_hero.png',
          fit: BoxFit.cover,
        ),
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 1320,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 16,
            vertical: isDesktop ? 40 : 24,
          ),
          child: isDesktop
              ? Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: textContent,
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 6,
                      child: imageContent,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    textContent,
                    const SizedBox(height: 24),
                    imageContent,
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================
  // 섹션 타이틀
  // ============================================================

  // ============================================================
  // 진행 중인 여행
  // ============================================================

  Widget _buildCurrentTripSection(
    bool isDesktop,
  ) {
    final plan = savedPlan;

    if (plan == null ||
        plan.totalSpotCount <= 0) {
      return const SizedBox.shrink();
    }

    final selectedIndex =
        savedPlans.indexWhere(
      (item) => item.id == plan.id,
    );
    
    final firstDay = plan.days.isNotEmpty
        ? plan.days.first
        : null;

    final todaySpots = firstDay?.spots ?? [];

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    final tripOverview = Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        const Text(
          '진행 중인 여행',
          style: TextStyle(
            fontSize: 13,
            color: secondaryText,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '${plan.regionName} 여행',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: primaryText,
          ),
        ),

        const SizedBox(height: 12),

        Text(
          '${plan.days.length}일 여행 · '
          '${plan.totalSpotCount}곳의 여행지',
          style: const TextStyle(
            fontSize: 15,
            color: secondaryText,
          ),
        ),

        const SizedBox(height: 24),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton(
              onPressed: _openItinerary,
              style: FilledButton.styleFrom(
                backgroundColor: snobGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: buttonShape,
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
              ),
              child: const Text(
                '일정 계속하기 →',
              ),
            ),

            OutlinedButton(
              onPressed: _completeTravel,
              style: OutlinedButton.styleFrom(
                foregroundColor: snobGreen,
                shape: buttonShape,
                side: const BorderSide(
                  color: cardBorder,
                ),
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
              ),
              child: const Text('여행 완료'),
            ),
          ],
        ),
      ],
    );

    final dayPreview = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F2),
        borderRadius:
            BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            'DAY ${firstDay?.day ?? 1} 일정',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: primaryText,
            ),
          ),

          const SizedBox(height: 16),

          if (todaySpots.isEmpty)
            const Text(
              '아직 추가된 여행지가 없어요.',
              style: TextStyle(
                color: secondaryText,
              ),
            ),

          for (int index = 0;
              index < todaySpots.length &&
                  index < 4;
              index++) ...[
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: snobGreen,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),

                Expanded(
                  child: Text(
                    todaySpots[index].name,
                    style: const TextStyle(
                      fontSize: 14,
                      color: primaryText,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
          ],

          if (todaySpots.length > 4)
            Text(
              '외 ${todaySpots.length - 4}곳',
              style: const TextStyle(
                fontSize: 13,
                color: secondaryText,
              ),
            ),
        ],
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 1320,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 16,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              const Divider(
                color: cardBorder,
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '나의 여행 일정',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight:
                            FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: '여행 일정 삭제',
                    onPressed: _deleteTravelPlan,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 22,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),


              GestureDetector(
                onHorizontalDragEnd: (details) {
                  final velocity =
                      details.primaryVelocity ?? 0;

                  if (velocity < -200) {
                    _selectSavedPlan(
                      selectedIndex + 1,
                    );
                  } else if (velocity > 200) {
                    _selectSavedPlan(
                      selectedIndex - 1,
                    );
                  }
                },
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.center,
                  children: [
                    if (savedPlans.length > 1)
                      SizedBox(
                        width: 40,
                        child: selectedIndex > 0
                            ? IconButton(
                                tooltip: '최근 여행',
                                onPressed: () {
                                  _selectSavedPlan(
                                    selectedIndex - 1,
                                  );
                                },
                                icon: Transform.translate(
                                  offset: const Offset(-16, 0),
                                  child: const Icon(
                                    Icons.chevron_left,
                                    size: 30,
                                    color: snobGreen,
                                  ),
                                ),
                              )
                            : null,
                      ),

                    Expanded(
                      child: AnimatedSize(
                        duration: const Duration(
                          milliseconds: 200,
                        ),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 700) {
                              return Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: tripOverview,
                                  ),
                                  const SizedBox(width: 32),
                                  Expanded(
                                    flex: 4,
                                    child: dayPreview,
                                  ),
                                ],
                              );
                            }

                            return Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                tripOverview,
                                const SizedBox(height: 24),
                                dayPreview,
                              ],
                            );
                          },
                        ),
                      ),
                    ),

                    if (savedPlans.length > 1)
                      SizedBox(
                        width: 40,
                        child: selectedIndex <
                                savedPlans.length - 1
                            ? IconButton(
                                tooltip: '이전 여행',
                                onPressed: () {
                                  _selectSavedPlan(
                                    selectedIndex + 1,
                                  );
                                },
                                icon: const Icon(
                                  Icons.chevron_right,
                                  size: 30,
                                  color: snobGreen,
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ),

              if (savedPlans.length > 1) ...[
                const SizedBox(height: 24),

                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (int i = 0;
                        i < savedPlans.length;
                        i++)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == selectedIndex
                              ? snobGreen
                              : cardBorder,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 여행 기록
  // ============================================================

  Widget _buildActionSection(
    bool isDesktop,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 1320,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 32 : 16,
            24,
            isDesktop ? 32 : 16,
            48,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Divider(
                color: cardBorder,
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '나의 여행 기록',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight:
                            FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),

                  TextButton(
                    onPressed:
                        _openRecordScreen,
                    style: TextButton.styleFrom(
                      foregroundColor:
                          snobGreen,
                    ),
                    child: const Text(
                      '여행 기록 보기 →',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Text(
                '다녀온 여행을 다시 확인하고 '
                '나만의 여행을 쌓아보세요.',
                style: TextStyle(
                  fontSize: 14,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: snobGreen,
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final bool isDesktop =
                    constraints.maxWidth >= 900;

                final bool isTablet =
                    constraints.maxWidth >= 600 &&
                    constraints.maxWidth < 900;

                return RefreshIndicator(
                  color: snobGreen,
                  onRefresh: _loadTravelPlan,
                  child: CustomScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _buildHero(
                          isDesktop,
                          isTablet,
                        ),
                      ),

                      SliverToBoxAdapter(
                        child:
                            _buildCurrentTripSection(
                          isDesktop,
                        ),
                      ),

                      SliverToBoxAdapter(
                        child: _buildActionSection(
                          isDesktop,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
