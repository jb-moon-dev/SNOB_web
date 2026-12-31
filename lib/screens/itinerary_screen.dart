
import 'package:flutter/material.dart';

import '../../models/travel_plan.dart';
import '../../services/travel_plan_storage.dart';
import '../../services/kakao_local_service.dart';
import '../../services/route_service.dart';
import 'place_search_sheet.dart';
import '../../widgets/tourism_image.dart';

import '../widgets/snob_logo.dart';
import '../widgets/bottom_navigation.dart';
import 'trip/course/result_screen.dart';

class ItineraryScreen extends StatefulWidget {
  final TravelPlan travelPlan;
  final bool fromCourse;

  const ItineraryScreen({
    super.key,
    required this.travelPlan,
    this.fromCourse = false,
  });

  @override
  State<ItineraryScreen> createState() =>
      _ItineraryScreenState();
}

class _ItineraryScreenState
    extends State<ItineraryScreen> {
  late TravelPlan travelPlan;

  int selectedDayIndex = 0;

  static const int defaultStartMinute = 9 * 60;

  final RouteService _routeService = RouteService();

  bool _recalculatingRoutes = false;

  int _routeCalculationToken = 0;

  @override
  void initState() {
    super.initState();

    travelPlan = widget.travelPlan;

    if (travelPlan.days.isEmpty) {
      travelPlan.days.add(
        TravelDay(day: 1),
      );
    }

    _normalizeCurrentDay();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTravelTimes(
        showMessage: false,
      );
    });
  }

  @override
  void dispose() {
    _routeCalculationToken++;
    _routeService.dispose();
    super.dispose();
  }

  // ============================================================
  // 현재 Day
  // ============================================================

  TravelDay get currentDay {
    _normalizeCurrentDay();

    return travelPlan.days[selectedDayIndex];
  }

  void _normalizeCurrentDay() {
    if (travelPlan.days.isEmpty) {
      travelPlan.days.add(
        TravelDay(day: 1),
      );
    }

    if (selectedDayIndex >= travelPlan.days.length) {
      selectedDayIndex = 0;
    }

    if (selectedDayIndex < 0) {
      selectedDayIndex = 0;
    }
  }

  // ============================================================
  // 저장
  // ============================================================

  Future<void> _savePlan() async {
    travelPlan.updatedAt = DateTime.now();

    await TravelPlanStorage.saveTravelPlan(
      travelPlan,
    );
  }

  // ============================================================
  // 시간
  // ============================================================

  String _formatMinute(int? minute) {
    if (minute == null) {
      return '--:--';
    }

    final hour = (minute ~/ 60) % 24;
    final min = minute % 60;

    return '${hour.toString().padLeft(2, '0')}:'
        '${min.toString().padLeft(2, '0')}';
  }

  String _durationText(int minutes) {
    if (minutes < 60) {
      return '$minutes분';
    }

    final hour = minutes ~/ 60;
    final remain = minutes % 60;

    if (remain == 0) {
      return '$hour시간';
    }

    return '$hour시간 $remain분';
  }

  int? get _dayStartMinute {
    if (currentDay.spots.isEmpty) {
      return null;
    }

    return currentDay.spots.first.startMinute;
  }

  // ============================================================
  // 시간 자동 계산
  // 자동차 이동시간 기준으로 일정 시간 계산
  // ============================================================

  void _recalculateTimes({
    int? startMinute,
  }) {
    final spots = currentDay.spots;

    if (spots.isEmpty) {
      return;
    }

    int currentMinute =
        startMinute ??
            spots.first.startMinute ??
            defaultStartMinute;

    for (
      int i = 0;
      i < spots.length;
      i++
    ) {
      final spot = spots[i];

      spots[i] = spot.copyWith(
        startMinute: currentMinute,
        travelMinutesFromPrevious:
            i == 0
                ? 0
                : spot.travelMinutesFromPrevious,
        carTravelMinutesFromPrevious:
            i == 0
                ? 0
                : spot.carTravelMinutesFromPrevious,
      );

      currentMinute += spot.durationMinutes;

      if (i < spots.length - 1) {
        currentMinute +=
            spots[i + 1].carTravelMinutesFromPrevious;
      }
    }
  }

  // ============================================================
  // 실제 좌표 기반 이동시간 계산
  // 도보와 자동차 모두 자동 계산
  // ============================================================

  Future<void> _updateTravelTimes({
    bool showMessage = true,
  }) async {
    final dayIndex = selectedDayIndex;

    final spots = List<TravelSpot>.from(
      currentDay.spots,
    );

    if (spots.length < 2) {
      if (mounted) {
        setState(() {
          _recalculatingRoutes = false;
        });
      }
      return;
    }

    final token = ++_routeCalculationToken;

    setState(() {
      _recalculatingRoutes = true;
    });

    bool hasFallback = false;
    bool hasMissingCoordinates = false;

    try {
      for (
        int i = 1;
        i < spots.length;
        i++
      ) {
        final previous = spots[i - 1];
        final current = spots[i];

        if (previous.latitude == null ||
            previous.longitude == null ||
            current.latitude == null ||
            current.longitude == null) {
          hasMissingCoordinates = true;
          continue;
        }

        int? walkingMinutes;
        int? carMinutes;

        // 도보 이동시간 자동 계산
        try {
          final walkingRoute =
              await _routeService.getWalkingRoute(
            startLatitude: previous.latitude!,
            startLongitude: previous.longitude!,
            endLatitude: current.latitude!,
            endLongitude: current.longitude!,
          );

          walkingMinutes =
              walkingRoute.durationMinutes;

          if (!walkingRoute.fromApi) {
            hasFallback = true;
          }
        } catch (_) {
          // 도보 경로 계산 실패 시 기존 저장값 유지
        }

        if (!mounted) {
          return;
        }

        if (token != _routeCalculationToken) {
          return;
        }

        // 자동차 이동시간 자동 계산
        try {
          final drivingRoute =
              await _routeService.getDrivingRoute(
            startLatitude: previous.latitude!,
            startLongitude: previous.longitude!,
            endLatitude: current.latitude!,
            endLongitude: current.longitude!,
          );

          carMinutes =
              drivingRoute.durationMinutes;
        } catch (_) {
          // 자동차 경로 계산 실패 시 기존 저장값 유지
        }

        if (!mounted) {
          return;
        }

        if (token != _routeCalculationToken) {
          return;
        }

        // 사용자가 직접 설정한 도보 시간은 유지한다.
        // 사용자가 직접 설정한 자동차 시간도 유지한다.
        spots[i] = current.copyWith(
          travelMinutesFromPrevious:
              current.isTravelTimeManuallySet
                  ? current.travelMinutesFromPrevious
                  : walkingMinutes ??
                      current.travelMinutesFromPrevious,
          carTravelMinutesFromPrevious:
              current.isCarTravelTimeManuallySet
                  ? current.carTravelMinutesFromPrevious
                  : carMinutes ??
                      current.carTravelMinutesFromPrevious,
        );
      }

      if (!mounted) {
        return;
      }

      if (token != _routeCalculationToken) {
        return;
      }

      if (dayIndex != selectedDayIndex) {
        return;
      }

      setState(() {
        for (
          int i = 0;
          i < spots.length;
          i++
        ) {
          currentDay.spots[i] = spots[i];
        }

        if (currentDay.spots.isNotEmpty) {
          currentDay.spots[0] =
              currentDay.spots[0].copyWith(
            travelMinutesFromPrevious: 0,
            carTravelMinutesFromPrevious: 0,
            isTravelTimeManuallySet: false,
            isCarTravelTimeManuallySet: false,
          );
        }

        _recalculateTimes();
      });

      await _savePlan();

      if (!mounted || !showMessage) {
        return;
      }

      String message;

      if (hasMissingCoordinates) {
        message =
            '좌표가 없는 장소는 이동시간을 계산하지 못했어요.';
      } else if (hasFallback) {
        message =
            '일부 구간은 대체 경로를 사용해 계산했어요.';
      } else {
        message =
            '도보와 자동차 이동시간을 계산했어요.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    } finally {
      if (mounted &&
          token == _routeCalculationToken) {
        setState(() {
          _recalculatingRoutes = false;
        });
      }
    }
  }

  // ============================================================
  // 시작 시간
  // ============================================================

  Future<void> _showStartTimePicker() async {
    final initialMinute =
        _dayStartMinute ?? defaultStartMinute;

    final initialTime = TimeOfDay(
      hour: (initialMinute ~/ 60) % 24,
      minute: initialMinute % 60,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: '여행 시작 시간을 선택하세요',
      cancelText: '취소',
      confirmText: '설정',
    );

    if (picked == null) {
      return;
    }

    final newMinute =
        picked.hour * 60 + picked.minute;

    setState(() {
      _recalculateTimes(
        startMinute: newMinute,
      );
    });

    await _savePlan();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '여행 시작 시간이 '
          '${_formatMinute(newMinute)}로 설정됐어요.',
        ),
      ),
    );
  }

  // ============================================================
  // 장소 검색
  // ============================================================

  Future<void> _showRecommendedPlaces() async {
    await _savePlan();

    if (!mounted) return;

    if (widget.fromCourse &&
        Navigator.of(context).canPop()) {
      Navigator.pop(context);
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CourseResultScreen(
          regionName: travelPlan.regionName,
        ),
      ),
    );
  }

  Future<void> _showPlaceSearch() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFFFAFAF8),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: SizedBox(
          width: 860,
          height: 640,
          child: PlaceSearchSheet(
            dayNumbers: travelPlan.days
                .map((day) => day.day)
                .toList(),
            initialDayIndex: selectedDayIndex,

            initialAddedPlaceIds: travelPlan.days
                .expand((day) => day.spots)
                .map((spot) => spot.kakaoPlaceId)
                .whereType<String>()
                .toSet(),

            initialAddedPlaceNames: travelPlan.days
                .expand((day) => day.spots)
                .where((spot) =>
                    spot.kakaoPlaceId == null ||
                    spot.kakaoPlaceId.toString().isEmpty)
                .map((spot) => spot.name.trim())
                .toSet(),

            onAddPlace: _addKakaoPlace,
          ),
        ),
      ),
    );

    if (!mounted) return;
    setState(() {});
  }

  Future<String?> _addKakaoPlace(
    KakaoPlace place,
    int dayIndex,
  ) async {
    if (!mounted ||
        dayIndex < 0 ||
        dayIndex >= travelPlan.days.length) {
      return '선택한 일정을 찾을 수 없어요.';
    }

    final targetDay = travelPlan.days[dayIndex];

    final alreadyExists = targetDay.spots.any(
      (spot) =>
          spot.kakaoPlaceId == place.id ||
          spot.name == place.name,
    );

    if (alreadyExists) {
      return '이미 해당 일차에 추가된 장소예요.';
    }

    final isFirst = targetDay.spots.isEmpty;

    final spot = TravelSpot(
      name: place.name,
      category: place.categoryName,
      address: place.displayAddress,
      latitude: place.latitude,
      longitude: place.longitude,
      kakaoPlaceId: place.id,
      kakaoPlaceUrl: place.placeUrl,
      startMinute: null,
      durationMinutes: _defaultDurationForCategory(
        place.categoryName,
      ),
      travelMinutesFromPrevious: isFirst ? 0 : 20,
      carTravelMinutesFromPrevious: 0,
      isTravelTimeManuallySet: false,
      isCarTravelTimeManuallySet: false,
    );

    final previousSpots =
        List<TravelSpot>.from(targetDay.spots);
    final previousDayIndex = selectedDayIndex;

    _routeCalculationToken++;

    setState(() {
      _recalculatingRoutes = false;
      selectedDayIndex = dayIndex;
      currentDay.spots.add(spot);
      _recalculateTimes();
    });

    try {
      await _savePlan();
    } catch (e) {
      if (mounted) {
        setState(() {
          targetDay.spots
            ..clear()
            ..addAll(previousSpots);
          selectedDayIndex = previousDayIndex;
        });
      }

      return '일정을 저장하지 못했어요. 다시 시도해주세요.';
    }

    if (mounted) {
      try {
        await _updateTravelTimes(
          showMessage: false,
        );
      } catch (e) {
        debugPrint('이동시간 갱신 실패: $e');
      }
    }

    return null;
  }
  // ============================================================
  // 카테고리별 기본 체류시간
  // ============================================================

  int _defaultDurationForCategory(
    String? category,
  ) {
    final value = category ?? '';

    if (value.contains('박물관') ||
        value.contains('미술관')) {
      return 90;
    }

    if (value.contains('공원') ||
        value.contains('자연')) {
      return 90;
    }

    if (value.contains('전망')) {
      return 60;
    }

    if (value.contains('식당') ||
        value.contains('음식')) {
      return 60;
    }

    if (value.contains('카페')) {
      return 60;
    }

    return 60;
  }


  // ============================================================
  // 도보 / 자동차 이동시간 수동 변경
  // ============================================================

  Future<int?> _showDurationDialog({
    required String title,
    required int currentMinutes,
    required List<int> options,
  }) {
    return showDialog<int>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFFFAFAF8),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '닫기',
                        onPressed: () =>
                            Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    '현재 설정 · ${_durationText(currentMinutes)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF69736C),
                    ),
                  ),

                  const SizedBox(height: 24),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns =
                          constraints.maxWidth >= 300
                              ? 3
                              : 2;

                      final itemWidth =
                          (constraints.maxWidth -
                                  (columns - 1) * 8) /
                              columns;

                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: options.map((minutes) {
                          final selected =
                              currentMinutes == minutes;

                          return SizedBox(
                            width: itemWidth,
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () =>
                                  Navigator.pop(
                                dialogContext,
                                minutes,
                              ),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: selected
                                    ? const Color(0xFF1F4A3A)
                                    : Colors.white,
                                foregroundColor: selected
                                    ? Colors.white
                                    : const Color(0xFF343C36),
                                padding: EdgeInsets.zero,
                                side: BorderSide(
                                  color: selected
                                      ? const Color(0xFF1F4A3A)
                                      : const Color(0xFFDDE2DB),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                _durationText(minutes),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  
  Future<void> _changeTravelTime(
    TravelSpot spot, {
    required bool isWalking,
  }) async {
    final options = <int>[
      5,
      10,
      15,
      20,
      30,
      40,
      45,
      60,
      90,
    ];

    final selected = await _showDurationDialog(
      title: isWalking
          ? '도보 이동시간 변경'
          : '자동차 이동시간 변경',
      currentMinutes: isWalking
          ? spot.travelMinutesFromPrevious
          : spot.carTravelMinutesFromPrevious,
      options: options,
    );
    
    if (selected == null || !mounted) {
      return;
    }

    // 진행 중인 자동 경로 계산을 무효화한다.
    // 수동 설정값이 비동기 계산 결과로 덮어써지지 않도록 한다.
    _routeCalculationToken++;

    final index = currentDay.spots.indexWhere(
      (currentSpot) {
        if (spot.kakaoPlaceId != null &&
            spot.kakaoPlaceId!.isNotEmpty) {
          return currentSpot.kakaoPlaceId ==
              spot.kakaoPlaceId;
        }

        return currentSpot.name == spot.name &&
            currentSpot.latitude == spot.latitude &&
            currentSpot.longitude == spot.longitude;
      },
    );

    if (index == -1) {
      return;
    }

    setState(() {
      _recalculatingRoutes = false;

      if (isWalking) {
        currentDay.spots[index] =
            currentDay.spots[index].copyWith(
          travelMinutesFromPrevious: selected,
          isTravelTimeManuallySet: true,
        );
      } else {
        currentDay.spots[index] =
            currentDay.spots[index].copyWith(
          carTravelMinutesFromPrevious: selected,
          isCarTravelTimeManuallySet: true,
        );
      }

      _recalculateTimes();
    });

    await _savePlan();
  }

  // ============================================================
  // 체류시간 변경
  // ============================================================

  Future<void> _changeDuration(
    TravelSpot spot,
  ) async {
    final options = <int>[
      30,
      45,
      60,
      90,
      120,
      150,
      180,
    ];

    final selected = await _showDurationDialog(
      title: '체류시간 변경',
      currentMinutes: spot.durationMinutes,
      options: options,
    );
    
    if (selected == null || !mounted) {
      return;
    }

    final index =
        currentDay.spots.indexOf(spot);

    if (index == -1) {
      return;
    }

    setState(() {
      currentDay.spots[index] =
          currentDay.spots[index].copyWith(
        durationMinutes: selected,
      );

      _recalculateTimes();
    });

    await _savePlan();
  }

  // ============================================================
  // 삭제
  // ============================================================

  Future<void> _removeSpot(
    TravelSpot spot,
  ) async {
    _routeCalculationToken++;

    setState(() {
      _recalculatingRoutes = false;

      currentDay.spots.remove(spot);

      if (currentDay.spots.isNotEmpty) {
        currentDay.spots[0] =
            currentDay.spots[0].copyWith(
          travelMinutesFromPrevious: 0,
          carTravelMinutesFromPrevious: 0,
          isTravelTimeManuallySet: false,
          isCarTravelTimeManuallySet: false,
        );

        _recalculateTimes();
      }
    });

    await _updateTravelTimes(
      showMessage: false,
    );

    await _savePlan();
  }

  // ============================================================
  // 드래그 순서 변경
  // ============================================================

  Future<void> _reorderSpots(
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    _routeCalculationToken++;

    setState(() {
      _recalculatingRoutes = false;

      final spot =
          currentDay.spots.removeAt(oldIndex);

      currentDay.spots.insert(
        newIndex,
        spot,
      );

      if (currentDay.spots.isNotEmpty) {
        currentDay.spots[0] =
            currentDay.spots[0].copyWith(
          travelMinutesFromPrevious: 0,
          carTravelMinutesFromPrevious: 0,
          isTravelTimeManuallySet: false,
          isCarTravelTimeManuallySet: false,
        );
      }

      _recalculateTimes();
    });

    await _updateTravelTimes(
      showMessage: true,
    );

    await _savePlan();
  }

  // ============================================================
  // 전체 시간 재계산
  // ============================================================

  Future<void> _resetTimes() async {
    if (currentDay.spots.isEmpty) {
      return;
    }

    final start =
        _dayStartMinute ??
            defaultStartMinute;

    setState(() {
      _recalculateTimes(
        startMinute: start,
      );
    });

    await _savePlan();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '일정 시간이 다시 계산됐어요.',
        ),
      ),
    );
  }

  // ============================================================
  // 일정 완료
  // ============================================================

  void _onTravelComplete() {
    /*
     * 현재 제공된 ItineraryScreen에는
     * 여행 완료/TripRecord 생성 로직이 존재하지 않음.
     *
     * 따라서 기존 저장 로직을 임의로 변경하지 않기 위해
     * 여기서는 기존 완료 로직을 호출하지 않는다.
     *
     * 실제 완료 로직이 다른 파일에 있다면
     * 이 메서드에 해당 함수만 연결하면 된다.
     */
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '여행 완료 기능은 기존 완료 처리와 연결해주세요.',
        ),
      ),
    );
  }

  // ============================================================
  // Day 요약
  // ============================================================

  Widget _buildDaySummary() {
    final spots = currentDay.spots;

    int totalDuration = 0;
    int totalTravel = 0;

    for (final spot in spots) {
      totalDuration += spot.durationMinutes;

      // 상단 이동시간 합계는 자동차 기준
      totalTravel +=
          spot.carTravelMinutesFromPrevious;
    }

    final lastSpot =
        spots.isEmpty ? null : spots.last;

    int? finishMinute;

    if (lastSpot != null &&
        lastSpot.startMinute != null) {
      finishMinute =
          lastSpot.startMinute! +
              lastSpot.durationMinutes;
    }

    return Row(
      children: [
        Expanded(
          child: _WebSummaryItem(
            icon: Icons.location_on_outlined,
            title: '방문 장소',
            value: '${spots.length}곳',
          ),
        ),
        Expanded(
          child: _WebSummaryItem(
            icon: Icons.timelapse_outlined,
            title: '체류',
            value: _durationText(
              totalDuration,
            ),
          ),
        ),
        Expanded(
          child: _WebSummaryItem(
            icon: Icons.directions_car_outlined,
            title: '이동',
            value: _durationText(
              totalTravel,
            ),
          ),
        ),
        Expanded(
          child: _WebSummaryItem(
            icon: Icons.flag_outlined,
            title: '종료 예상',
            value: finishMinute == null
                ? '--:--'
                : _formatMinute(
                    finishMinute,
                  ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 시작 시간
  // ============================================================

  Widget _buildStartTimeCard() {
    final start = _dayStartMinute;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primary
                  .withOpacity(0.09),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.wb_sunny_outlined,
              color: Theme.of(context)
                  .colorScheme
                  .primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  '오늘 여행 시작',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  start == null
                      ? '시작 시간을 정해주세요'
                      : '${_formatMinute(start)}부터 시작',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: _showStartTimePicker,
            child: Text(
              start == null ? '설정' : '변경',
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 웹 Day 카드
  // ============================================================

  Widget _buildWebDayCards() {
    return Column(
      children: [
        for (
          int index = 0;
          index < travelPlan.days.length;
          index++
        )
          _buildWebDayCard(
            travelPlan.days[index],
            index,
          ),
      ],
    );
  }

  Widget _buildWebDayCard(
    TravelDay day,
    int index,
  ) {
    final selected =
        selectedDayIndex == index;

    return Padding(
      padding: const EdgeInsets.only(
        bottom: 10,
      ),
      child: OutlinedButton(
        onPressed: () async {
          _routeCalculationToken++;

          setState(() {
            selectedDayIndex = index;
            _recalculatingRoutes = false;
          });

          await _updateTravelTimes(
            showMessage: false,
          );
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: selected
              ? const Color(0xFFE7EFE9)
              : Colors.white,
          foregroundColor:
              const Color(0xFF1F4A3A),
          padding: const EdgeInsets.all(16),
          side: BorderSide(
            color: selected
                ? const Color(0xFF1F4A3A)
                : const Color(0xFFE3EAE5),
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(8),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAY ${day.day}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${day.spots.length}곳의 여행지',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF69736C),
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.chevron_right,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 이동 구간
  // 도보 / 자동차 각각 눌러서 수정
  // ============================================================

  Widget _buildTravelSegment(
    TravelSpot spot,
    int index,
  ) {
    if (index == 0) {
      return const SizedBox.shrink();
    }

    final walkingMinutes =
        spot.travelMinutesFromPrevious;

    final carMinutes =
        spot.carTravelMinutesFromPrevious;

    return Padding(
      padding: const EdgeInsets.only(
        left: 76,
        right: 20,
        top: 2,
        bottom: 12,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius:
              BorderRadius.circular(14),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            // 도보 이동시간 수정
            Expanded(
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(10),
                onTap: () => _changeTravelTime(
                  spot,
                  isWalking: true,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 2,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.directions_walk_outlined,
                        size: 18,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          '도보 ${_durationText(walkingMinutes)}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: Colors.grey.shade500,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
              color: Colors.grey.shade300,
            ),

            // 자동차 이동시간 수정
            Expanded(
              child: InkWell(
                borderRadius:
                    BorderRadius.circular(10),
                onTap: () => _changeTravelTime(
                  spot,
                  isWalking: false,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 2,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.directions_car_outlined,
                        size: 18,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          carMinutes <= 0
                              ? '자동차 계산 중'
                              : '차 ${_durationText(carMinutes)}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: Colors.grey.shade500,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 관광지 이미지
  // ============================================================

  Widget _buildSpotImage(
    TravelSpot spot,
  ) {
    /*
     * TravelSpot에 contentId가 있는 경우
     * 기존 TourismImage를 사용한다.
     *
     * contentId가 없는 Kakao 장소는
     * 임의 이미지를 사용하지 않고 기본 화면을 표시한다.
     */

    final dynamic contentId =
        spot.contentId;

    if (contentId == null ||
        contentId.toString().trim().isEmpty) {
      return Container(
        color: const Color(0xFFF0F2F0),
        child: Icon(
          Icons.landscape_outlined,
          size: 34,
          color: Colors.grey.shade400,
        ),
      );
    }

    return TourismImage(
      contentId: contentId.toString(),
      width: double.infinity,
      height: 150,
      fit: BoxFit.cover,
    );
  }

  PopupMenuItem<String> _buildMenuItem(
    String value,
    String label,
    IconData icon, {
    bool destructive = false,
  }) {
    final color = destructive
        ? const Color(0xFFB64B4B)
        : const Color(0xFF343C36);

    return PopupMenuItem<String>(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: destructive
                ? color
                : const Color(0xFF69736C),
          ),

          const SizedBox(width: 12),

          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
  
  // ============================================================
  // 장소 카드
  // ============================================================

  Widget _buildSpotCard(
    TravelSpot spot,
    int index,
  ) {
    final start = spot.startMinute;

    final finish = start == null
        ? null
        : start + spot.durationMinutes;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide =
            constraints.maxWidth >= 540;

        final Widget image = ClipRRect(
          borderRadius:
              BorderRadius.circular(8),
          child: SizedBox(
            width: isWide
                ? 145
                : double.infinity,
            height: 150,
            child: _buildSpotImage(spot),
          ),
        );

        final Widget info = Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${index + 1}. ${spot.name}',
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.4,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ),

                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.drag_handle,
                      color: Colors.grey,
                    ),
                  ),
                ),

                PopupMenuButton<String>(
                  tooltip: '일정 수정',
                  icon: const Icon(
                    Icons.more_horiz,
                    size: 22,
                    color: Color(0xFF69736C),
                  ),
                  color: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  elevation: 3,
                  shadowColor: Colors.black12,
                  position: PopupMenuPosition.under,
                  constraints: const BoxConstraints(
                    minWidth: 248,
                    maxWidth: 270,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(
                      color: Color(0xFFE3EAE5),
                    ),
                  ),
                  onSelected: (value) {
                    if (value == 'duration') {
                      _changeDuration(spot);
                    }

                    if (value == 'walking') {
                      _changeTravelTime(
                        spot,
                        isWalking: true,
                      );
                    }

                    if (value == 'car') {
                      _changeTravelTime(
                        spot,
                        isWalking: false,
                      );
                    }

                    if (value == 'route') {
                      _updateTravelTimes();
                    }

                    if (value == 'delete') {
                      _removeSpot(spot);
                    }
                  },
                  itemBuilder: (_) => [
                    _buildMenuItem(
                      'duration',
                      '체류시간 변경',
                      Icons.schedule_outlined,
                    ),
                    _buildMenuItem(
                      'walking',
                      '도보 이동시간 변경',
                      Icons.directions_walk_outlined,
                    ),
                    _buildMenuItem(
                      'car',
                      '자동차 이동시간 변경',
                      Icons.directions_car_outlined,
                    ),
                    _buildMenuItem(
                      'route',
                      '이동시간 다시 계산',
                      Icons.refresh,
                    ),
                    const PopupMenuDivider(height: 12),
                    _buildMenuItem(
                      'delete',
                      '장소 삭제',
                      Icons.delete_outline,
                      destructive: true,
                    ),
                  ],
                ),
              ],
            ),

            if (spot.category != null) ...[
              const SizedBox(height: 5),
              Text(
                spot.category!,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF69736C),
                ),
              ),
            ],

            if (spot.address != null) ...[
              const SizedBox(height: 5),
              Text(
                spot.address!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF69736C),
                ),
              ),
            ],

            const SizedBox(height: 14),

            Text(
              start == null
                  ? '시간 미정'
                  : '${_formatMinute(start)}'
                    ' → '
                    '${_formatMinute(finish)}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F4A3A),
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.schedule,
                  text:
                      '체류 ${_durationText(spot.durationMinutes)}',
                ),

                if (index > 0) ...[
                  _InfoChip(
                    icon:
                        Icons.directions_walk_outlined,
                    text:
                        '도보 ${_durationText(spot.travelMinutesFromPrevious)}',
                  ),
                  _InfoChip(
                    icon:
                        Icons.directions_car_outlined,
                    text:
                        '자동차 ${_durationText(spot.carTravelMinutesFromPrevious)}',
                  ),
                ],

                if (spot.snobScore != null)
                  _InfoChip(
                    icon: Icons.eco_outlined,
                    text:
                        'SNOB ${spot.snobScore!.toStringAsFixed(0)}',
                  ),
              ],
            ),

            if (spot.congestion != null) ...[
              const SizedBox(height: 10),

              Text(
                '평균 혼잡도 '
                '${spot.congestion!.toStringAsFixed(1)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF69736C),
                ),
              ),
            ],
          ],
        );

        return Dismissible(
          key: ValueKey(
            '${currentDay.day}_'
            '${spot.kakaoPlaceId ?? spot.name}_'
            '$index',
          ),
          direction: DismissDirection.endToStart,
          onDismissed: (_) {
            _removeSpot(spot);
          },
          background: Container(
            color: Colors.red.shade50,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(
              right: 24,
            ),
            child: const Icon(
              Icons.delete_outline,
              color: Colors.red,
            ),
          ),
          child: Container(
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
            child: isWide
                ? Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      image,

                      const SizedBox(width: 20),

                      Expanded(child: info),
                    ],
                  )
                : Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      image,

                      const SizedBox(height: 16),

                      info,
                    ],
                  ),
          ),
        );
      },
    );
  }

  // ============================================================
  // Timeline
  // ============================================================

  Widget _buildTimeline() {
    return Stack(
      children: [
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            0,
            4,
            0,
            160,
          ),
          buildDefaultDragHandles: false,
          itemCount: currentDay.spots.length,
          onReorder: _reorderSpots,
          itemBuilder: (context, index) {
            final spot =
                currentDay.spots[index];

            return Column(
              key: ValueKey(
                'timeline_'
                '${currentDay.day}_'
                '${spot.kakaoPlaceId ?? spot.name}_'
                '$index',
              ),
              children: [
                if (index > 0)
                  _buildTravelSegment(
                    spot,
                    index,
                  ),
                _buildSpotCard(
                  spot,
                  index,
                ),
              ],
            );
          },
        ),

        if (_recalculatingRoutes)
          Positioned(
            top: 10,
            left: 20,
            right: 20,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius:
                    BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    '실제 이동 경로 계산 중...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // Empty
  // ============================================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.route_outlined,
                size: 42,
                color: Theme.of(context)
                    .colorScheme
                    .primary,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              '아직 일정이 없어요.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '장소를 검색해서 추가하면\n'
              '실제 위치를 기준으로 이동시간도 계산해드려요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _showPlaceSearch,
              icon: const Icon(Icons.search),
              label: const Text('장소 검색'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 웹 헤더
  // ============================================================

  Widget _buildWebHeader() {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'TRAVEL PLANNER',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context)
                      .colorScheme
                      .primary,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${travelPlan.regionName} 여행',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '여행 날짜별 일정을 한눈에 확인하고 '
                '원하는 순서로 자유롭게 수정해보세요.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 20),

        SizedBox(
          width: 200,
          height: 48,
          child: FilledButton.icon(
            onPressed: _showPlaceSearch,
            icon: const Icon(
              Icons.add_location_alt_outlined,
              size: 18,
            ),
            label: const Text('장소 검색'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        SizedBox(
          width: 200,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _updateTravelTimes,
            icon: const Icon(
              Icons.route_outlined,
              size: 18,
            ),
            label: const Text(
              '이동시간 다시 계산',
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        SizedBox(
          width: 200,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _showRecommendedPlaces,
            icon: const Icon(
              Icons.explore_outlined,
              size: 18,
            ),
            label: const Text(
              '추천 관광지 다시보기',
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 여행 완료 영역
  // ============================================================

  Widget _buildCompleteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 20,
      ),
      child: const Text(
        '여행을 마친 후 홈 화면의 진행 중인 여행에서 '
        '여행 완료를 눌러 기록을 남길 수 있어요.',
        style: TextStyle(
          fontSize: 13,
          height: 1.6,
          color: Color(0xFF69736C),
        ),
      ),
    );
  }

  // ============================================================
  // Desktop
  // ============================================================

  Widget _buildDesktopLayout() {
    final hasSpots =
        currentDay.spots.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        40,
        34,
        40,
        80,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(
            maxWidth: 1280,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildWebHeader(),

              const SizedBox(height: 32),

              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  // ------------------------------------------------
                  // Day 목록
                  // ------------------------------------------------

                  SizedBox(
                    width: 260,
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '여행 일정',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildWebDayCards(),
                      ],
                    ),
                  ),

                  const SizedBox(width: 28),

                  // ------------------------------------------------
                  // 선택된 Day
                  // ------------------------------------------------

                  Expanded(
                    child: Container(
                      padding:
                          const EdgeInsets.all(
                        28,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(
                          28,
                        ),
                        border: Border.all(
                          color: Colors
                              .grey.shade200,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withOpacity(
                              0.025,
                            ),
                            blurRadius: 20,
                            offset:
                                const Offset(
                              0,
                              8,
                            ),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      'DAY ${currentDay.day}',
                                      style:
                                          TextStyle(
                                        fontSize:
                                            12,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                        color: Theme.of(
                                          context,
                                        )
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    Text(
                                      '오늘의 여행 일정',
                                      style:
                                          const TextStyle(
                                        fontSize:
                                            23,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed:
                                    _showStartTimePicker,
                                icon: const Icon(
                                  Icons
                                      .schedule_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  _dayStartMinute ==
                                          null
                                      ? '시작 시간 설정'
                                      : _formatMinute(
                                          _dayStartMinute,
                                        ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(
                            height: 22,
                          ),

                          _buildDaySummary(),

                          const SizedBox(
                            height: 14,
                          ),

                          _buildStartTimeCard(),

                          const SizedBox(
                            height: 24,
                          ),

                          if (hasSpots)
                            _buildTimeline()
                          else
                            SizedBox(
                              height: 400,
                              child:
                                  _buildEmptyState(),
                            ),

                          const SizedBox(
                            height: 10,
                          ),

                          _buildCompleteCard(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Mobile
  // ============================================================

  Widget _buildMobileLayout() {
    final hasSpots =
        currentDay.spots.isNotEmpty;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(
            20,
            22,
            20,
            18,
          ),
          color: Colors.white,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'TRAVEL PLANNER',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context)
                      .colorScheme
                      .primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${travelPlan.regionName} 여행',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 72,
                child: ListView.builder(
                  scrollDirection:
                      Axis.horizontal,
                  itemCount:
                      travelPlan.days.length,
                  itemBuilder:
                      (context, index) {
                    final day =
                        travelPlan.days[index];

                    final selected =
                        selectedDayIndex ==
                            index;

                    return GestureDetector(
                      onTap: () async {
                        _routeCalculationToken++;

                        setState(() {
                          selectedDayIndex = index;
                          _recalculatingRoutes = false;
                        });

                        await _updateTravelTimes(
                          showMessage: false,
                        );
                      },
                      child:
                          AnimatedContainer(
                        duration:
                            const Duration(
                          milliseconds: 200,
                        ),
                        width: 82,
                        margin:
                            const EdgeInsets
                                .only(
                          right: 10,
                        ),
                        decoration:
                            BoxDecoration(
                          color: selected
                              ? Theme.of(
                                  context,
                                )
                                  .colorScheme
                                  .primary
                              : Colors.white,
                          borderRadius:
                              BorderRadius.circular(
                            16,
                          ),
                          border: Border.all(
                            color: selected
                                ? Theme.of(
                                    context,
                                  )
                                    .colorScheme
                                    .primary
                                : Colors.grey
                                    .shade200,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                          children: [
                            Text(
                              'DAY ${day.day}',
                              style: TextStyle(
                                fontSize: 11,
                                color: selected
                                    ? Colors.white
                                    : Colors.grey,
                              ),
                            ),
                            const SizedBox(
                              height: 4,
                            ),
                            Text(
                              '${day.spots.length}곳',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.bold,
                                color: selected
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              16,
              16,
              16,
              100,
            ),
            child: Column(
              children: [
                _buildStartTimeCard(),

                const SizedBox(height: 12),

                Container(
                  padding:
                      const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(
                      18,
                    ),
                  ),
                  child: _buildDaySummary(),
                ),

                const SizedBox(height: 14),

                if (hasSpots)
                  _buildTimeline()
                else
                  SizedBox(
                    height: 400,
                    child: _buildEmptyState(),
                  ),

                const SizedBox(height: 10),

                _buildCompleteCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFFAFAF8),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: SafeArea(
          bottom: false,
          child: SnobWebHeader(
            onHome: () async {
              await _savePlan();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const BottomNavigation(),
                ),
                (route) => false,
              );
            },
            actions: [
              IconButton(
                tooltip: '이전 화면',
                onPressed: () {
                  Navigator.maybePop(context);
                },
                icon: const Icon(
                  Icons.arrow_back,
                ),
              ),

              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'route') {
                    _updateTravelTimes();
                  }

                  if (value == 'reset_time') {
                    _resetTimes();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'route',
                    child: Text(
                      '실제 이동시간 다시 계산',
                    ),
                  ),
                  PopupMenuItem(
                    value: 'reset_time',
                    child: Text(
                      '일정 시간 다시 계산',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1000) {
            return _buildDesktopLayout();
          }

          return _buildMobileLayout();
        },
      ),
      floatingActionButton:
          MediaQuery.of(context).size.width < 1000
              ? SizedBox(
                  width: 120,
                  height: 52,
                  child: FloatingActionButton.extended(
                    onPressed: _showPlaceSearch,
                    backgroundColor:
                        Theme.of(context)
                            .colorScheme
                            .primary,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    icon: const Icon(
                      Icons.search,
                      size: 20,
                    ),
                    label: const Text(
                      '장소 검색',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        26,
                      ),
                    ),
                  ),
                )
              : null,
    );
  }
}

// ================================================================
// Web Summary Item
// ================================================================

class _WebSummaryItem
    extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _WebSummaryItem({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment:
          MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 18,
          color: Theme.of(context)
              .colorScheme
              .primary,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ================================================================
// Info Chip
// ================================================================

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius:
            BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: Colors.grey.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
