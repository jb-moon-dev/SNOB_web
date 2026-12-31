import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/trip_record_storage.dart';

import '../widgets/snob_logo.dart';
import '../widgets/bottom_navigation.dart';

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
        return AlertDialog(
          title: const Text(
            '여행 기록을 삭제할까요?',
          ),
          content: Text(
            '${record.regionName} 여행 기록이 삭제됩니다.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              child: const Text('삭제'),
            ),
          ],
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
      return Image.memory(
        base64Decode(photo),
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

  void _openAlbum(int initialIndex) {
    final photos = widget.record.photoPaths;

    if (photos.isEmpty) return;

    int index = initialIndex;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              insetPadding:
                  const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(
                  maxWidth: 900,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height:
                      MediaQuery.of(context)
                              .size
                              .height *
                          0.78,
                  child: Column(
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Text(
                              '${index + 1} / ${photos.length}',
                              style: const TextStyle(
                                fontWeight:
                                    FontWeight.w700,
                              ),
                            ),

                            const Spacer(),

                            IconButton(
                              tooltip: '닫기',
                              onPressed: () {
                                Navigator.pop(
                                  dialogContext,
                                );
                              },
                              icon: const Icon(
                                Icons.close,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: InteractiveViewer(
                          key: ValueKey(index),
                          child: _buildPhoto(
                            photos[index],
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),

                      Padding(
                        padding:
                            const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: '이전 사진',
                              onPressed: index > 0
                                  ? () {
                                      setDialogState(() {
                                        index--;
                                      });
                                    }
                                  : null,
                              icon: const Icon(
                                Icons.chevron_left,
                              ),
                            ),

                            const SizedBox(width: 24),

                            IconButton(
                              tooltip: '다음 사진',
                              onPressed:
                                  index < photos.length - 1
                                      ? () {
                                          setDialogState(() {
                                            index++;
                                          });
                                        }
                                      : null,
                              icon: const Icon(
                                Icons.chevron_right,
                              ),
                            ),
                          ],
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
  }

  // ============================================================
  // 여행 사진 갤러리
  // ============================================================

  Future<void> _setCoverPhoto(int index) async {
    final photos = widget.record.photoPaths;

    if (index <= 0 || index >= photos.length) {
      return;
    }

    setState(() {
      final selectedPhoto = photos.removeAt(index);
      photos.insert(0, selectedPhoto);
    });

    await _saveRecord(
      showMessage: false,
    );
  }
  
  Widget _buildAlbum() {
    final photos = widget.record.photoPaths;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment:
              WrapCrossAlignment.center,
          children: [
            Text(
              '여행 앨범 · ${photos.length}장',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),

            OutlinedButton.icon(
              onPressed: _addPhoto,
              icon: const Icon(
                Icons.add_a_photo_outlined,
                size: 18,
              ),
              label: const Text('사진 추가'),
            ),
            
            if (photos.isNotEmpty)
              TextButton(
                onPressed: () => _openAlbum(0),
                child: const Text('전체 보기'),
              ),
          ],
        ),

        const SizedBox(height: 18),

        if (photos.isEmpty)
          Container(
            width: double.infinity,
            height: 240,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EDE8),
              borderRadius:
                  BorderRadius.circular(8),
            ),
            child: const Text(
              '여행 사진을 추가해 보세요.',
            ),
          )
        else ...[
          InkWell(
            onTap: () => _openAlbum(0),
            borderRadius:
                BorderRadius.circular(8),
            child: ClipRRect(
              borderRadius:
                  BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: _buildPhoto(
                  photos.first,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          if (photos.length > 1)
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection:
                    Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final isCover = index == 0;

                  return SizedBox(
                    width: 100,
                    height: 100,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        InkWell(
                          onTap: () =>
                              _openAlbum(index),
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(6),
                            child: _buildPhoto(
                              photos[index],
                            ),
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
                                onPressed: () =>
                                    _setCoverPhoto(index),
                                icon: Icon(
                                  isCover
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 20,
                                  color: isCover
                                      ? Colors.white
                                      : const Color(0xFF1F4A3A),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                  return InkWell(
                    onTap: () =>
                        _openAlbum(index),
                    child: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(6),
                      child: SizedBox(
                        width: 100,
                        height: 100,
                        child:
                            _buildPhoto(
                          photos[index],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ],
    );
  }

  // ============================================================
  // 방문 장소 및 여행 일기
  // ============================================================

  Widget _buildDetails() {
    final record = widget.record;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        const Text(
          '방문한 여행지',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 18),

        if (record.visitedPlaces.isEmpty)
          const Text('방문한 여행지가 없습니다.')
        else
          for (
            int i = 0;
            i < record.visitedPlaces.length;
            i++
          )
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),
              child: Text(
                '${i + 1}. ${record.visitedPlaces[i]}',
                style: const TextStyle(
                  fontSize: 16,
                ),
              ),
            ),

        const SizedBox(height: 20),

        const Divider(),

        const SizedBox(height: 24),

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
          decoration: const InputDecoration(
            hintText:
                '여행에서 느낀 점을 기록해 보세요.',
            filled: true,
            fillColor: Colors.white,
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
                            child: _buildAlbum(),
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
