import 'package:flutter/material.dart';

import '../../models/travel_plan.dart';
import '../../services/saved_place_storage.dart';
import '../../widgets/snob_logo.dart';
import '../../widgets/bottom_navigation.dart';

class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({
    super.key,
  });

  @override
  State<SavedPlacesScreen> createState() =>
      _SavedPlacesScreenState();
}

class _SavedPlacesScreenState
    extends State<SavedPlacesScreen> {
  List<TravelSpot> places = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlaces();
  }

  // ============================================================
  // 저장한 장소 불러오기
  // ============================================================

  Future<void> _loadPlaces() async {
    try {
      final result =
          await SavedPlaceStorage.loadPlaces();

      if (!mounted) return;

      setState(() {
        places = result;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('저장한 장소 불러오기 실패: $e');

      if (!mounted) return;

      setState(() {
        places = [];
        isLoading = false;
      });
    }
  }

  // ============================================================
  // 저장한 장소 삭제
  // ============================================================

  Future<void> _removePlace(
    TravelSpot spot,
  ) async {
    try {
      await SavedPlaceStorage.removePlace(
        spot,
      );

      await _loadPlaces();
    } catch (e) {
      debugPrint('저장한 장소 삭제 실패: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '장소를 삭제하지 못했어요.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAF8),

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: SafeArea(
          bottom: false,
          child: SnobWebHeader(
            onHome: () {
              Navigator.of(context)
                  .pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (_) =>
                      const BottomNavigation(),
                ),
                (route) => false,
              );
            },
            actions: [
              IconButton(
                tooltip: '뒤로 가기',
                onPressed: () {
                  Navigator.maybePop(context);
                },
                icon: const Icon(
                  Icons.arrow_back,
                ),
              ),
            ],
          ),
        ),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(
                  maxWidth: 1000,
                ),
                child: RefreshIndicator(
                  onRefresh: _loadPlaces,
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding:
                        const EdgeInsets.all(28),
                    children: [
                      const Text(
                        '저장한 여행지',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        '${places.length}곳의 저장한 여행지',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF69736C),
                        ),
                      ),

                      const SizedBox(height: 24),

                      if (places.isEmpty)
                        _buildEmpty()
                      else
                        for (final place in places) ...[
                          _buildPlaceItem(place),
                          const Divider(height: 1),
                        ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  // ============================================================
  // 장소 하나
  // ============================================================

  Widget _buildPlaceItem(
    TravelSpot place,
  ) {
    final details = <String>[
      if (place.category != null &&
          place.category!.trim().isNotEmpty)
        place.category!,

      if (place.address != null &&
          place.address!.trim().isNotEmpty)
        place.address!,
    ];

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(
        vertical: 14,
      ),
      leading: const Icon(
        Icons.location_on_outlined,
        color: Color(0xFF1F4A3A),
        size: 26,
      ),
      title: Text(
        place.name,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: details.isEmpty
          ? null
          : Text(
              details.join('\n'),
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: Color(0xFF69736C),
              ),
            ),
      trailing: IconButton(
        tooltip: '저장 해제',
        onPressed: () => _removePlace(place),
        icon: const Icon(
          Icons.favorite,
          color: Color(0xFF1F4A3A),
        ),
      ),
    );
  }

  // ============================================================
  // 저장한 장소 없음
  // ============================================================

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              width: 76,
              height: 76,

              decoration:
                  BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    BorderRadius.circular(24),
              ),

              child: Icon(
                Icons.favorite_border_rounded,
                size: 38,
                color: Colors.grey.shade400,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              '저장한 장소가 없어요',

              style: TextStyle(
                fontSize: 19,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              '마음에 드는 여행지를 저장하면\n'
              '여기에서 다시 볼 수 있어요.',

              textAlign:
                  TextAlign.center,

              style: TextStyle(
                fontSize: 13,
                color:
                    Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
