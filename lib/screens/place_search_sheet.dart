import 'package:flutter/material.dart';

import '../../../services/kakao_local_service.dart';

class PlaceSearchSheet extends StatefulWidget {
  final List<int> dayNumbers;
  final int initialDayIndex;
  final Set<String> initialAddedPlaceIds;
  final Set<String> initialAddedPlaceNames;
  final Future<String?> Function(
    KakaoPlace,
    int,
  )? onAddPlace;

  const PlaceSearchSheet({
    super.key,
    this.dayNumbers = const [1],
    this.initialDayIndex = 0,
    this.initialAddedPlaceIds = const {},
    this.initialAddedPlaceNames = const {},
    this.onAddPlace,
  });

  @override
  State<PlaceSearchSheet> createState() =>
      _PlaceSearchSheetState();
}

class _PlaceSearchSheetState
    extends State<PlaceSearchSheet> {
  static const Color green = Color(0xFF1F4A3A);
  static const Color muted = Color(0xFF69736C);

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _scrollController = ScrollController();
  final _service = KakaoLocalService();

  List<KakaoPlace> _results = [];
  final Set<String> _addedPlaceIds = {};

  KakaoPlace? _selectedPlace;

  late int _selectedDayIndex;

  bool _loading = false;
  bool _adding = false;

  String? _error;
  String? _addError;
  String? _success;

  @override
  void initState() {
    super.initState();
    _addedPlaceIds.addAll(
      widget.initialAddedPlaceIds,
    );

    _selectedDayIndex =
        widget.initialDayIndex >= 0 &&
                widget.initialDayIndex <
                    widget.dayNumbers.length
            ? widget.initialDayIndex
            : 0;

    _controller.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _search() async {
    final query = _controller.text.trim();

    if (query.isEmpty || _loading || _adding) {
      return;
    }

    _focusNode.unfocus();

    setState(() {
      _loading = true;
      _error = null;
      _addError = null;
      _success = null;
      _selectedPlace = null;
      _results = [];
    });

    try {
      final results = await _service.searchPlaces(query);

      if (!mounted) return;

      setState(() {
        _results = results;
        _loading = false;

        if (results.isEmpty) {
          _error = '검색 결과가 없어요.\n'
              '장소명을 조금 다르게 입력해보세요.';
        }
      });

      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _confirmAdd() async {
    final place = _selectedPlace;

    if (place == null || _adding) return;

    final dayIndex = _selectedDayIndex;

    if (dayIndex < 0 ||
        dayIndex >= widget.dayNumbers.length) {
      return;
    }

    final onAddPlace = widget.onAddPlace;

    if (onAddPlace == null) {
      Navigator.pop(context, place);
      return;
    }

    setState(() {
      _adding = true;
      _addError = null;
    });

    try {
      final error = await onAddPlace(place, dayIndex);

      if (!mounted) return;

      setState(() {
        _adding = false;

        if (error != null) {
          _addError = error;
        } else {
          _addedPlaceIds.add(place.id.toString());

          _success =
              '${place.name} · '
              '${widget.dayNumbers[dayIndex]}일차에 추가됐어요.';

          _selectedPlace = null;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _adding = false;
        _addError = '장소를 추가하지 못했어요.';
      });
    }
  }

  Widget _buildSearchBar() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFDDE2DB),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 6),

          const Icon(
            Icons.search,
            size: 21,
            color: muted,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -4),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                enabled: !_loading && !_adding,
                textAlignVertical: TextAlignVertical.center,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  hintText: '장소명을 검색하세요',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),

          if (_controller.text.isNotEmpty)
            IconButton(
              onPressed: _loading || _adding
                  ? null
                  : () {
                      _controller.clear();

                      setState(() {
                        _results = [];
                        _selectedPlace = null;
                        _error = null;
                        _addError = null;
                        _success = null;
                      });

                      _focusNode.requestFocus();
                    },
              icon: const Icon(
                Icons.close,
                size: 18,
              ),
            ),
          
          SizedBox(
            height: 38,
            width: 76,
            child: FilledButton(
              onPressed: _loading ||
                      _adding ||
                      _controller.text.trim().isEmpty
                  ? null
                  : _search,
              style: FilledButton.styleFrom(
                backgroundColor: green,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      '검색',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_error != null) {
      return Center(
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: muted,
            height: 1.6,
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      itemCount: _results.length,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        color: Color(0xFFE3EAE5),
      ),
      itemBuilder: (context, index) {
        final place = _results[index];

        final selected =
            _selectedPlace?.id == place.id;

        return Material(
          color: selected
              ? const Color(0xFFE8EFE9)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _adding
                ? null
                : () {
                    _focusNode.unfocus();

                    setState(() {
                      _selectedPlace = place;
                      _success = null;
                      _addError = null;
                    });
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 20,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        if (place.categoryName != null) ...[
                          const SizedBox(height: 5),

                          Text(
                            place.categoryName!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: muted,
                            ),
                          ),
                        ],

                        const SizedBox(height: 5),

                        Text(
                          place.displayAddress,
                          style: const TextStyle(
                            fontSize: 13,
                            color: muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  Icon(
                    _addedPlaceIds.contains(
                          place.id.toString(),
                        ) ||
                        widget.initialAddedPlaceNames.contains(
                          place.name.trim(),
                        )
                        ? Icons.check
                        : Icons.add,
                    color: green,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDayPanel() {
    final place = _selectedPlace;

    if (place == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2EE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '선택한 장소',
                    style: TextStyle(
                      fontSize: 12,
                      color: muted,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: '선택 취소',
                  onPressed: _adding
                      ? null
                      : () {
                          setState(() {
                            _selectedPlace = null;
                            _addError = null;
                          });
                        },
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                  ),
                ),
              ],
            ),

            Text(
              place.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 20),

            const Divider(
              color: Color(0xFFDDE2DB),
            ),

            const SizedBox(height: 16),

            const Text(
              '추가할 여행 일정',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),

            for (
              int i = 0;
              i < widget.dayNumbers.length;
              i++
            )
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: _adding
                    ? null
                    : () {
                        setState(() {
                          _selectedDayIndex = i;
                          _addError = null;
                        });
                      },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedDayIndex == i
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: _selectedDayIndex == i
                            ? green
                            : const Color(0xFFA8B3AA),
                        size: 20,
                      ),

                      const SizedBox(width: 10),

                      Text(
                        '${widget.dayNumbers[i]}일차',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              _selectedDayIndex == i
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (_addError != null) ...[
              const SizedBox(height: 12),

              Text(
                _addError!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12,
                ),
              ),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                onPressed:
                    _adding || widget.dayNumbers.isEmpty
                        ? null
                        : _confirmAdd,
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _adding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.dayNumbers.isEmpty
                            ? '추가할 일정 없음'
                            : '${widget.dayNumbers[_selectedDayIndex]}일차에 추가 →',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_adding,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '장소 추가',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: '닫기',
                  onPressed: _adding
                      ? null
                      : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const SizedBox(height: 20),

            _buildSearchBar(),

            const SizedBox(height: 12),

            SizedBox(
              height: 30,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _success ??
                      (_results.isEmpty
                          ? ''
                          : '검색 결과 ${_results.length}곳'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: _success != null
                        ? green
                        : muted,
                    fontWeight: _success != null
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide =
                      constraints.maxWidth >= 600;

                  if (!isWide) {
                    return Column(
                      children: [
                        Expanded(
                          child: _buildResults(),
                        ),

                        AnimatedSize(
                          duration: const Duration(
                            milliseconds: 220,
                          ),
                          curve: Curves.easeInOut,
                          child: _selectedPlace == null
                              ? const SizedBox.shrink()
                              : SizedBox(
                                  height:
                                      constraints.maxHeight *
                                          0.6,
                                  width: double.infinity,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.only(
                                      top: 12,
                                    ),
                                    child: _buildDayPanel(),
                                  ),
                                ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildResults(),
                      ),

                      AnimatedSize(
                        duration: const Duration(
                          milliseconds: 220,
                        ),
                        curve: Curves.easeInOut,
                        alignment: Alignment.centerLeft,
                        clipBehavior: Clip.hardEdge,
                        child: _selectedPlace == null
                            ? const SizedBox(width: 0)
                            : SizedBox(
                                width: 286,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(
                                    left: 16,
                                  ),
                                  child: _buildDayPanel(),
                                ),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    _service.dispose();
    super.dispose();
  }
}
