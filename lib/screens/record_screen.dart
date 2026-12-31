import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/trip_record_storage.dart';

import '../widgets/snob_logo.dart';
import '../widgets/bottom_navigation.dart';
import 'dart:typed_data';

// ================================================================
// 기록 화면
// ================================================================

class RecordScreen extends StatefulWidget {
  final bool showBackButton;

  const RecordScreen({
    super.key,
    this.showBackButton = false,
  });

  @override
  State<RecordScreen> createState() => RecordScreenState();
}

class RecordScreenState extends State<RecordScreen> {
  // 실제 저장된 여행 기록
  List<TripRecord> _records = [];

  bool _isLoading = true;

  // ==============================================================
  // 초기화
  // ==============================================================

  @override
  void initState() {
    super.initState();

    loadRecords();
  }

  // ==============================================================
  // 여행 기록 불러오기
  // ==============================================================

  Future<void> loadRecords() async {
    final records = await TripRecordStorage.loadRecords();

    if (!mounted) return;

    setState(() {
      _records = records;
      _isLoading = false;
    });
  }

  // ==============================================================
  // 기록 목록에서 사진 추가
  // ==============================================================

  Future<void> _addPhotoToRecord(int index) async {
    final picker = ImagePicker();

    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image == null) {
      return;
    }

    final bytes = await image.readAsBytes();

    final base64Image = base64Encode(bytes);

    final record = _records[index];

    final updatedRecord = TripRecord(
      visitedPlacesByDay: record.visitedPlacesByDay,
      regionName: record.regionName,
      startDate: record.startDate,
      endDate: record.endDate,
      createdAt: record.createdAt,
      diary: record.diary,
      photoPaths: [
        ...record.photoPaths,
        base64Image,
      ],
      personalityType: record.personalityType,
      recommendedRegion: record.recommendedRegion,
      visitedPlaces: List<String>.from(
        record.visitedPlaces,
      ),
    );

    await TripRecordStorage.updateRecord(
      index,
      updatedRecord,
    );

    await loadRecords();
  }

  // ==============================================================
  // 날짜 표시
  // ==============================================================

  String _formatDate(DateTime date) {
    return '${date.year}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ==============================================================
  // 여행 기간
  // ==============================================================

  int _getTravelDays(TripRecord record) {
    final difference = record.endDate
        .difference(record.startDate)
        .inDays;

    return difference + 1;
  }

  // ==============================================================
  // 여행 기록 삭제
  // ==============================================================

  Future<void> _deleteRecord(int index) async {
    final record = _records[index];

    final shouldDelete = await showDialog<bool>(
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
                          '여행 기록을 삭제할까요?',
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
                    '저장된 여행 기록이 삭제됩니다.',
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

    await TripRecordStorage.deleteRecord(
      index,
    );

    await loadRecords();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '여행 기록이 삭제되었어요.',
        ),
      ),
    );
  }

  // ==============================================================
  // 기록 상세 화면
  // ==============================================================

  Future<void> _openRecord(int index) async {
    final record = _records[index];

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          return TravelRecordDetailScreen(
            record: record,
            recordIndex: index,
          );
        },
      ),
    );

    // 상세 화면에서 수정된 내용을 다시 불러오기
    await loadRecords();
  }

  // ==============================================================
  // 대표 사진
  // ==============================================================

  Widget _buildRecordImage(
    TripRecord record,
  ) {
    if (record.photoPaths.isEmpty) {
      return Container(
        width: double.infinity,
        color: const Color(0xFFEFF1ED),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_outlined,
              size: 42,
              color: Colors.grey.shade500,
            ),
            const SizedBox(
              height: 10,
            ),
            Text(
              '여행 사진을 추가해보세요',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    try {
      return Image.memory(
        base64Decode(
          record.photoPaths.first,
        ),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (
          context,
          error,
          stackTrace,
        ) {
          return Container(
            color: const Color(0xFFEFF1ED),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 40,
                  color: Colors.grey.shade500,
                ),
                const SizedBox(
                  height: 8,
                ),
                Text(
                  '사진을 불러올 수 없어요',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (_) {
      return Container(
        color: const Color(0xFFEFF1ED),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 40,
              color: Colors.grey.shade500,
            ),
            const SizedBox(
              height: 8,
            ),
            Text(
              '사진을 불러올 수 없어요',
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }
  }

  // ==============================================================
  // 여행 기록 카드
  // ==============================================================

  Widget _buildRecordCard(
    int index,
    TripRecord record,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openRecord(index),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: _buildRecordImage(record),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              '${record.regionName} 여행',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              '${_formatDate(record.startDate)}'
              ' — '
              '${_formatDate(record.endDate)}',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF69736C),
              ),
            ),

            const SizedBox(height: 10),

            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                Text(
                  '${record.visitedPlaces.length}곳 방문',
                ),
                Text(
                  '${_getTravelDays(record)}일 여행',
                ),
                Text(
                  '사진 ${record.photoPaths.length}장',
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                TextButton.icon(
                  onPressed: () =>
                      _addPhotoToRecord(index),
                  icon: const Icon(
                    Icons.add_a_photo_outlined,
                    size: 18,
                  ),
                  label: const Text('사진 추가'),
                ),

                const Spacer(),

                IconButton(
                  onPressed: () =>
                      _deleteRecord(index),
                  tooltip: '기록 삭제',
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 여행 기록 요약
  // ============================================================

  Widget _buildSummaryItem(
    String title,
    String value,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF69736C),
          ),
        ),

        const SizedBox(height: 8),

        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F4A3A),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 빈 기록 화면
  // ============================================================

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.symmetric(
        vertical: 80,
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.photo_album_outlined,
              size: 48,
              color: Colors.grey,
            ),

            SizedBox(height: 20),

            Text(
              '아직 여행 기록이 없어요.',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),

            SizedBox(height: 10),

            Text(
              '여행을 완료하면 사진과 추억을 기록할 수 있어요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF69736C),
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 기록 목록 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFFAFAF8),

      appBar: widget.showBackButton
          ? PreferredSize(
              preferredSize:
                  const Size.fromHeight(72),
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
            )
          : null,

      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final isDesktop =
                      constraints.maxWidth >= 900;

                  return RefreshIndicator(
                    onRefresh: loadRecords,
                    child: SingleChildScrollView(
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
                            maxWidth: 1240,
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '나의 여행 기록',
                                      style: TextStyle(
                                        fontSize:
                                            isDesktop ? 36 : 28,
                                        fontWeight:
                                            FontWeight.w800,
                                      ),
                                    ),
                                  ),

                                  IconButton(
                                    onPressed: loadRecords,
                                    tooltip: '새로고침',
                                    icon: const Icon(
                                      Icons.refresh,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),

                              const Text(
                                '다녀온 여행을 사진과 함께 다시 만나보세요.',
                                style: TextStyle(
                                  fontSize: 15,
                                  color:
                                      Color(0xFF69736C),
                                ),
                              ),

                              const SizedBox(height: 32),

                              Wrap(
                                spacing: 48,
                                runSpacing: 24,
                                children: [
                                  _buildSummaryItem(
                                    '총 여행',
                                    '${_records.length}회',
                                  ),

                                  _buildSummaryItem(
                                    '최근 여행',
                                    _records.isEmpty
                                        ? '-'
                                        : _records.first.regionName,
                                  ),

                                  _buildSummaryItem(
                                    '최근 여행일',
                                    _records.isEmpty
                                        ? '-'
                                        : _formatDate(
                                            _records.first.startDate,
                                          ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 30),

                              const Divider(),

                              const SizedBox(height: 30),

                              if (_records.isEmpty)
                                _buildEmptyState()
                              else
                                LayoutBuilder(
                                  builder: (
                                    context,
                                    gridConstraints,
                                  ) {
                                    final width =
                                        gridConstraints.maxWidth;

                                    final columns =
                                        width >= 1000
                                            ? 3
                                            : width >= 600
                                                ? 2
                                                : 1;

                                    final cardWidth =
                                        (width -
                                                (columns - 1) * 24) /
                                            columns;

                                    return Wrap(
                                      spacing: 24,
                                      runSpacing: 36,
                                      children: [
                                        for (
                                          int index = 0;
                                          index < _records.length;
                                          index++
                                        )
                                          SizedBox(
                                            width: cardWidth,
                                            child:
                                                _buildRecordCard(
                                              index,
                                              _records[index],
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ==================================================================
// 여행 기록 상세 화면
// ==================================================================

class TravelRecordDetailScreen extends StatefulWidget {
  final TripRecord record;

  final int recordIndex;

  const TravelRecordDetailScreen({
    super.key,
    required this.record,
    required this.recordIndex,
  });

  @override
  State<TravelRecordDetailScreen> createState() =>
      _TravelRecordDetailScreenState();
}

class _TravelRecordDetailScreenState
    extends State<TravelRecordDetailScreen> {
  late TextEditingController _diaryController;
  final Map<String, Uint8List> _photoBytesCache = {};

  // ==============================================================
  // 사진 추가
  // ==============================================================

  Future<void> _addPhoto() async {
    final picker = ImagePicker();

    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image == null) {
      return;
    }

    final bytes = await image.readAsBytes();

    final base64Image = base64Encode(bytes);

    if (!mounted) {
      return;
    }

    setState(() {
      widget.record.photoPaths.add(
        base64Image,
      );
    });

    // 사진을 추가한 즉시 저장
    await _saveRecord(
      showMessage: false,
    );
  }

  // ==============================================================
  // 초기화
  // ==============================================================

  @override
  void initState() {
    super.initState();

    _diaryController = TextEditingController(
      text: widget.record.diary,
    );
  }

  // ==============================================================
  // 종료
  // ==============================================================

  @override
  void dispose() {
    _diaryController.dispose();

    super.dispose();
  }

  // ==============================================================
  // 기록 저장
  // ==============================================================

  Future<void> _saveRecord({
    bool showMessage = true,
  }) async {
    final updatedRecord = TripRecord(
      visitedPlacesByDay: widget.record.visitedPlacesByDay,
      regionName: widget.record.regionName,
      startDate: widget.record.startDate,
      endDate: widget.record.endDate,
      createdAt: widget.record.createdAt,
      diary: _diaryController.text.trim(),
      photoPaths: List<String>.from(
        widget.record.photoPaths,
      ),
      personalityType: widget.record.personalityType,
      recommendedRegion:
          widget.record.recommendedRegion,
      visitedPlaces: List<String>.from(
        widget.record.visitedPlaces,
      ),
    );

    await TripRecordStorage.updateRecord(
      widget.recordIndex,
      updatedRecord,
    );

    if (!mounted) {
      return;
    }

    if (showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '여행 기록이 저장되었습니다.',
          ),
        ),
      );
    }
  }

  // ==============================================================
  // 날짜
  // ==============================================================

  String _formatDate(DateTime date) {
    return '${date.year}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ==============================================================
  // Build
  // ==============================================================

  // ============================================================
  // 사진 표시
  // ============================================================

  Widget _buildPhoto(
    String photo, {
    BoxFit fit = BoxFit.cover,
  }) {
    try {
      final bytes = _photoBytesCache.putIfAbsent(
        photo,
        () => base64Decode(photo),
      );

      return Image.memory(
        bytes,
        gaplessPlayback: true,
        width: double.infinity,
        height: double.infinity,
        fit: fit,
        errorBuilder: (_, __, ___) {
          return const Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 36,
            ),
          );
        },
      );
    } catch (_) {
      return const Center(
        child: Text(
          '사진을 불러올 수 없어요.',
        ),
      );
    }
  }

  // ============================================================
  // 전체 사진 앨범
  // ============================================================

  Future<void> _openAlbum(
    int initialIndex, {
    bool fromGrid = false,
  }) async {
    final photos = widget.record.photoPaths;

    if (photos.isEmpty) return;

    int index = initialIndex;
    bool isBusy = false;

    final openGrid = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setViewerState) {
            final hasPhoto = photos.isNotEmpty;

            final safeIndex = hasPhoto
                ? index.clamp(0, photos.length - 1).toInt()
                : 0;

            return Dialog(
              backgroundColor: const Color(0xFFFAFAF8),
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: SizedBox(
                width: 1000,
                height:
                    MediaQuery.of(context).size.height *
                        0.82,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: '전체 보기',
                            color: const Color(0xFF1F4A3A),
                            onPressed: isBusy
                                ? null
                                : () => Navigator.pop(
                                      dialogContext,
                                      true,
                                    ),
                            icon: const Icon(
                              Icons.grid_view_rounded,
                            ),
                          ),

                          const Spacer(),

                          Text(
                            '${hasPhoto ? safeIndex + 1 : 0}'
                            ' / ${photos.length}',
                            style: const TextStyle(
                              color: const Color(0xFF1F4A3A),
                              fontSize: 15,
                            ),
                          ),

                          const Spacer(),

                          IconButton(
                            tooltip: '사진 삭제',
                          	color: const Color(0xFF1F4A3A),
                            onPressed: isBusy || !hasPhoto
                                ? null
                                : () async {
                                    final shouldDelete =
                                        await showDialog<bool>(
                                      context: context,
                                      builder: (confirmContext) {
                                        return Dialog(
                                          backgroundColor:
                                              const Color(0xFFFAFAF8),
                                          surfaceTintColor:
                                              Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: SizedBox(
                                            width: 360,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(24),
                                              child: Column(
                                                mainAxisSize:
                                                    MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      const Expanded(
                                                        child: Text(
                                                          '사진을 삭제할까요?',
                                                          style: TextStyle(
                                                            fontSize: 20,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color:
                                                                Color(0xFF303832),
                                                          ),
                                                        ),
                                                      ),

                                                      IconButton(
                                                        tooltip: '닫기',
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          confirmContext,
                                                          false,
                                                        ),
                                                        icon: const Icon(
                                                          Icons.close,
                                                          size: 20,
                                                          color:
                                                              Color(0xFF69736C),
                                                        ),
                                                      ),
                                                    ],
                                                  ),

                                                  const SizedBox(height: 8),

                                                  const Text(
                                                    '삭제한 사진은 복구할 수 없어요.',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          Color(0xFF69736C),
                                                    ),
                                                  ),

                                                  const SizedBox(height: 24),

                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.end,
                                                    children: [
                                                      TextButton(
                                                        style:
                                                            TextButton.styleFrom(
                                                          fixedSize:
                                                              const Size(88, 44),
                                                          padding:
                                                              EdgeInsets.zero,
                                                          backgroundColor:
                                                              Colors.transparent,
                                                          foregroundColor:
                                                              const Color(0xFF69736C),
                                                          overlayColor:
                                                              const Color(0xFF69736C),
                                                          side: BorderSide.none,
                                                          shape:
                                                              RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          confirmContext,
                                                          false,
                                                        ),
                                                        child:
                                                            const Text('취소'),
                                                      ),

                                                      const SizedBox(width: 8),

                                                      FilledButton(
                                                        style:
                                                            FilledButton.styleFrom(
                                                          fixedSize:
                                                              const Size(88, 44),
                                                          padding:
                                                              EdgeInsets.zero,
                                                          backgroundColor:
                                                              const Color(0xFFF5E7E7),
                                                          foregroundColor:
                                                              const Color(0xFFAB4747),
                                                          elevation: 0,
                                                          side: BorderSide.none,
                                                          shadowColor:
                                                              Colors.transparent,
                                                          shape:
                                                              RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                          confirmContext,
                                                          true,
                                                        ),
                                                        child:
                                                            const Text('삭제'),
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

                                    if (shouldDelete != true ||
                                        !dialogContext.mounted) {
                                      return;
                                    }

                                    setViewerState(() {
                                      isBusy = true;
                                    });

                                    await _deleteAlbumPhoto(
                                      safeIndex,
                                    );

                                    if (!dialogContext.mounted) {
                                      return;
                                    }

                                    if (photos.isEmpty) {
                                      Navigator.pop(dialogContext);
                                      return;
                                    }

                                    setViewerState(() {
                                      index = safeIndex.clamp(
                                        0,
                                        photos.length - 1,
                                      ).toInt();

                                      isBusy = false;
                                    });
                                  },
                            icon: const Icon(
                              Icons.delete_outline,
                            ),
                          ),

                          IconButton(
                            tooltip: '닫기',
                            color: const Color(0xFF1F4A3A),
                            onPressed: isBusy
                                ? null
                                : () => Navigator.pop(
                                      dialogContext,
                                    ),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: '이전 사진',
                         	  color: const Color(0xFF1F4A3A),
                            disabledColor: const Color(0xFFDCE3DE),
                            onPressed: !isBusy &&
                                    safeIndex > 0
                                ? () {
                                    setViewerState(() {
                                      index--;
                                    });
                                  }
                                : null,
                            icon: const RotatedBox(
                              quarterTurns: 2,
                              child: Icon(
                                Icons.chevron_right,
                                size: 32,
                              ),
                            ),
                          ),

                          Expanded(
                            child: hasPhoto
                                ? InteractiveViewer(
                                    key: ValueKey(
                                      '${safeIndex}_${photos.length}',
                                    ),
                                    child: _buildPhoto(
                                      photos[safeIndex],
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),

                          IconButton(
                            tooltip: '다음 사진',
                            color: const Color(0xFF1F4A3A),
                            disabledColor: const Color(0xFFDCE3DE),
                            onPressed: !isBusy &&
                                    safeIndex < photos.length - 1
                                ? () {
                                    setViewerState(() {
                                      index++;
                                    });
                                  }
                                : null,
                            icon: const Icon(
                              Icons.chevron_right,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF1F4A3A),
                          disabledForegroundColor: const Color(0xFF69736C),
                        ),
                        onPressed: isBusy ||
                                !hasPhoto ||
                                safeIndex == 0
                            ? null
                            : () async {
                                final selected =
                                    photos[safeIndex];

                                setViewerState(() {
                                  isBusy = true;
                                });

                                await _setCoverPhoto(safeIndex);

                                if (!dialogContext.mounted) {
                                  return;
                                }

                                setViewerState(() {
                                  index = photos.indexOf(selected);

                                  if (index < 0) index = 0;

                                  isBusy = false;
                                });
                              },
                        icon: Icon(
                          safeIndex == 0
                              ? Icons.star
                              : Icons.star_border,
                        ),
                        label: Text(
                          safeIndex == 0
                              ? '현재 대표사진'
                              : '대표사진으로 설정',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (openGrid == true &&
        !fromGrid &&
        mounted &&
        photos.isNotEmpty) {
      await _openAllPhotos();
    }
  }
  
  // ============================================================
  // 여행 사진 갤러리
  // ============================================================

  bool _isChangingPhotoOrder = false;

  Future<bool> _deleteAlbumPhoto(int index) async {
    final photos = widget.record.photoPaths;

    if (_isChangingPhotoOrder ||
        index < 0 ||
        index >= photos.length) {
      return false;
    }

    final removedPhoto = photos[index];

    setState(() {
      _isChangingPhotoOrder = true;
      photos.removeAt(index);
    });

    try {
      await _saveRecord(showMessage: false);
      return true;
    } catch (_) {
      if (mounted) {
        setState(() {
          photos.insert(index, removedPhoto);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('사진 삭제에 실패했습니다.'),
          ),
        );
      }

      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isChangingPhotoOrder = false;
        });
      }
    }
  }
  
  Future<void> _setCoverPhoto(int index) async {
    await _changePhotoOrder(
      index,
      0,
      allowCoverChange: true,
    );
  }

  Future<void> _changePhotoOrder(
    int from,
    int to, {
    bool allowCoverChange = false,
  }) async {
    final photos = widget.record.photoPaths;

    if (_isChangingPhotoOrder ||
        from <= 0 ||
        from >= photos.length ||
        to < 0 ||
        to >= photos.length ||
        from == to ||
        (to == 0 && !allowCoverChange)) {
      return;
    }

    final previousOrder = List<String>.from(photos);

    setState(() {
      _isChangingPhotoOrder = true;

      final photo = photos.removeAt(from);
      photos.insert(to, photo);
    });

    try {
      await _saveRecord(showMessage: false);
    } catch (_) {
      if (mounted) {
        setState(() {
          photos
            ..clear()
            ..addAll(previousOrder);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('사진 순서를 저장하지 못했습니다.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isChangingPhotoOrder = false;
        });
      }
    }
  }

  Widget _buildAlbumPhotoTile(
    int index, {
    required VoidCallback onOpen,
    required VoidCallback onCover,
  }) {
    final photos = widget.record.photoPaths;
    final isCover = index == 0;

    return Stack(
      fit: StackFit.expand,
      children: [
        InkWell(
          onTap: onOpen,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildPhoto(photos[index]),
          ),
        ),

        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: isCover
                ? const Color(0xFF1F4A3A)
                : Colors.white,
            shape: const CircleBorder(),
            child: SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: isCover
                    ? '현재 대표사진'
                    : '대표사진으로 설정',
                onPressed: isCover ||
                        _isChangingPhotoOrder
                    ? null
                    : onCover,
                icon: Icon(
                  isCover
                      ? Icons.star
                      : Icons.star_border,
                  size: 18,
                  color: isCover
                      ? Colors.white
                      : const Color(0xFF1F4A3A),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openAllPhotos() async {
    final photos = widget.record.photoPaths;

    if (photos.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setAlbumState) {

            Future<void> updateOrder(
              Future<void> operation,
            ) async {
              setAlbumState(() {});

              await operation;

              if (dialogContext.mounted) {
                setAlbumState(() {});
              }
            }

            return Dialog(
              backgroundColor: Colors.white,
              insetPadding:
                  const EdgeInsets.all(20),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(16),
              ),
              child: SizedBox(
                width: 900,
                height:
                    MediaQuery.of(context).size.height *
                        0.8,

                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '여행 앨범 · ${photos.length}장',
                              style: const TextStyle(
                                fontSize: 22,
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

                      const Text(
                        '대표사진을 제외한 사진은 드래그하여 순서를 변경할 수 있어요.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF69736C),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final columns =
                                constraints.maxWidth >= 700
                                    ? 4
                                    : constraints.maxWidth >= 450
                                        ? 3
                                        : 2;

                            return GridView.builder(
                              itemCount: photos.length,

                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1,
                              ),

                              itemBuilder: (context, index) {
                                final tile =
                                    _buildAlbumPhotoTile(
                                  index,
                                  onOpen: () async {
                                    await _openAlbum(
                                      index,
                                      fromGrid: true,
                                    );

                                    if (!dialogContext.mounted) {
                                      return;
                                    }

                                    if (photos.isEmpty) {
                                      Navigator.pop(
                                        dialogContext,
                                      );
                                    } else {
                                      setAlbumState(() {});
                                    }
                                  },
                                  onCover: () {
                                    updateOrder(
                                      _setCoverPhoto(index),
                                    );
                                  },
                                );

                                if (index == 0) {
                                  return tile;
                                }

                                return DragTarget<int>(
                                  onWillAcceptWithDetails:
                                      (details) {
                                    return
                                        !_isChangingPhotoOrder &&
                                        details.data > 0 &&
                                        details.data != index;
                                  },

                                  onAcceptWithDetails:
                                      (details) {
                                    updateOrder(
                                      _changePhotoOrder(
                                        details.data,
                                        index,
                                      ),
                                    );
                                  },

                                  builder: (
                                    context,
                                    candidateData,
                                    rejectedData,
                                  ) {
                                    final feedback = Material(
                                      color: Colors.transparent,
                                      child: SizedBox(
                                        width: 120,
                                        height: 120,
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: _buildPhoto(
                                            photos[index],
                                          ),
                                        ),
                                      ),
                                    );

                                    final draggable =
                                        Draggable<int>(
                                      data: index,
                                      maxSimultaneousDrags:
                                          _isChangingPhotoOrder
                                              ? 0
                                              : 1,
                                      feedback: feedback,
                                      childWhenDragging:
                                          Opacity(
                                        opacity: 0.65,
                                        child: tile,
                                      ),
                                      child: tile,
                                    );

                                    return Container(
                                      foregroundDecoration:
                                          candidateData.isNotEmpty
                                              ? BoxDecoration(
                                                  border:
                                                      Border.all(
                                                    color:
                                                        const Color(0xFF1F4A3A),
                                                    width: 3,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                )
                                              : null,
                                      child: draggable,
                                    );
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (mounted) {
      setState(() {});
    }
  }
  
  Widget _buildAlbum() {
    final photos = widget.record.photoPaths;

    final previewCount =
        photos.length > 5 ? 5 : photos.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '여행 앨범 · ${photos.length}장',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            if (photos.isNotEmpty)
              TextButton(
                onPressed: _openAllPhotos,
                child: const Text('전체 보기'),
              ),
          ],
        ),

        const SizedBox(height: 18),

        LayoutBuilder(
          builder: (context, constraints) {
            return GridView.builder(
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              physics:
                  const NeverScrollableScrollPhysics(),

              gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:
                    constraints.maxWidth >= 450 ? 3 : 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 4 / 3,
              ),

              itemCount: previewCount + 1,

              itemBuilder: (context, index) {
                if (index == previewCount) {
                  return Material(
                    color: const Color(0xFFEAF2EC),
                    borderRadius:
                        BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius:
                          BorderRadius.circular(10),
                      onTap: _addPhoto,
                      child: const Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add,
                            size: 28,
                            color: Color(0xFF1F4A3A),
                          ),

                          SizedBox(height: 8),

                          Text('사진 추가'),
                        ],
                      ),
                    ),
                  );
                }

                return _buildAlbumPhotoTile(
                  index,
                  onOpen: () => _openAlbum(index),
                  onCover: () => _setCoverPhoto(index),
                );
              },
            );
          },
        ),
      ],
    );
  }

  // ============================================================
  // 방문 장소 및 여행 일기
  // ============================================================

  Widget _buildDetails() {
    final record = widget.record;

    final dayEntries = record.visitedPlacesByDay.entries
        .where((entry) => entry.value.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '방문한 여행지',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 24),

        if (dayEntries.isNotEmpty) ...[
          for (final entry in dayEntries)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'DAY ${entry.key}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F4A3A),
                        ),
                      ),

                      const Spacer(),

                      Text(
                        '${entry.value.length}곳 방문',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF69736C),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  for (int i = 0;
                      i < entry.value.length;
                      i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                      ),
                      child: Text(
                        '${i + 1}. ${entry.value[i]}',
                        style: const TextStyle(
                          fontSize: 15,
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),

                  const Divider(
                    color: Color(0xFFE3EAE5),
                  ),
                ],
              ),
            ),
        ] else if (record.visitedPlaces.isNotEmpty) ...[
          for (int i = 0;
              i < record.visitedPlaces.length;
              i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),
              child: Text(
                '${i + 1}. ${record.visitedPlaces[i]}',
                style: const TextStyle(
                  fontSize: 15,
                ),
              ),
            ),
        ] else
          const Text(
            '방문한 여행지가 없습니다.',
            style: TextStyle(
              color: Color(0xFF69736C),
            ),
          ),
      ],
    );
  }
  
  Widget _buildDiary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '여행 일기',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 16),

        TextField(
          controller: _diaryController,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: '여행에서 느낀 점을 기록해 보세요.',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFDCE3DE),
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        FilledButton(
          onPressed: () => _saveRecord(),
          child: const Text('기록 저장'),
        ),
      ],
    );
  }

  // ============================================================
  // 여행 기록 상세 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return Scaffold(
      backgroundColor:
          const Color(0xFFFAFAF8),

      appBar: PreferredSize(
        preferredSize:
            const Size.fromHeight(72),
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
                  Navigator.pop(context);
                },
                icon: const Icon(
                  Icons.arrow_back,
                ),
              ),
            ],
          ),
        ),
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop =
              constraints.maxWidth >= 900;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 20,
              vertical: isDesktop ? 40 : 24,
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
                      '${record.regionName} 여행',
                      style: TextStyle(
                        fontSize:
                            isDesktop ? 36 : 28,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      '${_formatDate(record.startDate)}'
                      ' — '
                      '${_formatDate(record.endDate)}'
                      '  ·  ${record.visitedPlaces.length}곳 방문',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF69736C),
                      ),
                    ),

                    const SizedBox(height: 36),

                    if (isDesktop)
                      Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                _buildAlbum(),

                                const SizedBox(height: 32),

                                _buildDiary(),
                              ],
                            ),
                          ),

                          const SizedBox(width: 48),

                          Expanded(
                            flex: 4,
                            child: _buildDetails(),
                          ),
                        ],
                      )
                    else ...[
                      _buildAlbum(),

                      const SizedBox(height: 36),

                      _buildDiary(),

                      const SizedBox(height: 36),

                      _buildDetails(),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
