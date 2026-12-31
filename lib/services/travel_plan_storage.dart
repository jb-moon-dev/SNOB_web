
import 'package:shared_preferences/shared_preferences.dart';

import '../models/travel_plan.dart';

class TravelPlanStorage {
  static const String _legacyKey =
      'current_travel_plan';

  static const String _key =
      'travel_plans_v2';

  static Future<void> _pending =
      Future<void>.value();

  static Future<void> _enqueue(
    Future<void> Function() action,
  ) {
    final result =
        _pending.then((_) => action());

    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );

    return result;
  }

  static List<TravelPlan> _readPlans(
    SharedPreferences prefs,
  ) {
    final stored = prefs.getStringList(_key);
    final plans = <TravelPlan>[];

    // 기존 여행 일정 호환
    final legacy = prefs.getString(_legacyKey);

    final sources = stored ??
        (legacy == null
            ? <String>[]
            : <String>[legacy]);

    for (final source in sources) {
      try {
        plans.add(
          TravelPlan.fromJsonString(source),
        );
      } catch (_) {}
    }

    plans.sort(
      (a, b) =>
          b.updatedAt.compareTo(a.updatedAt),
    );

    return plans;
  }

  static Future<List<TravelPlan>>
      loadTravelPlans() async {
    await _pending;

    final prefs =
        await SharedPreferences.getInstance();

    return _readPlans(prefs);
  }

  static Future<TravelPlan?>
      loadTravelPlan() async {
    final plans = await loadTravelPlans();

    return plans.isEmpty
        ? null
        : plans.first;
  }

  static Future<void> saveTravelPlan(
    TravelPlan plan,
  ) {
    return _enqueue(() async {
      final prefs =
          await SharedPreferences.getInstance();

      final plans = _readPlans(prefs);

      final index = plans.indexWhere(
        (item) => item.id == plan.id,
      );

      if (index >= 0) {
        plans[index] = plan;
      } else {
        plans.add(plan);
      }

      final success = await prefs.setStringList(
        _key,
        plans.map(
          (item) => item.toJsonString(),
        ).toList(),
      );

      if (!success) {
        throw StateError(
          '여행 일정 저장에 실패했습니다.',
        );
      }
    });
  }

  static Future<void> deleteTravelPlan({
    String? planId,
  }) {
    return _enqueue(() async {
      final prefs =
          await SharedPreferences.getInstance();

      final plans = _readPlans(prefs);

      if (plans.isEmpty) return;

      final targetId =
          planId ?? plans.first.id;

      plans.removeWhere(
        (item) => item.id == targetId,
      );

      final success = await prefs.setStringList(
        _key,
        plans.map(
          (item) => item.toJsonString(),
        ).toList(),
      );

      if (!success) {
        throw StateError(
          '여행 일정 삭제에 실패했습니다.',
        );
      }
    });
  }
}
