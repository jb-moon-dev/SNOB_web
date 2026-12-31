import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'questions.dart';
import 'question_model.dart';
import 'score_manager.dart';

import 'type_matcher.dart';
import 'result_data.dart';
import 'result_screen.dart';

import 'package:snob/snob/user_vector.dart';
import 'package:snob/snob/recommendation_engine.dart';
import 'package:snob/snob/region_vector.dart';

import '../../../widgets/snob_logo.dart';
import '../../../widgets/bottom_navigation.dart';

// 현재 여행 성향 저장
import '../../../services/personality_storage.dart';

class PersonalityTestScreen extends StatefulWidget {
  const PersonalityTestScreen({super.key});

  @override
  State<PersonalityTestScreen> createState() =>
      _PersonalityTestScreenState();
}

class _PersonalityTestScreenState
    extends State<PersonalityTestScreen> {
  // ============================================================
  // 기존 테스트 상태
  // ============================================================

  int currentQuestion = 0;

  final ScoreManager scoreManager = ScoreManager();

  late List<Question> shuffledQuestions;

  late List<List<Answer>> _answerOrders;

  List<Answer> get shuffledAnswers =>
      _answerOrders[currentQuestion];

  final Map<int, Answer> _selectedAnswers = {};

  bool _isFinishing = false;

  // ============================================================
  // SNOB Web 디자인
  // ============================================================

  static const Color snobGreen =
      Color(0xFF1F4A3A);

  static const Color backgroundColor =
      Color(0xFFFAFAF8);

  static const Color textColor =
      Color(0xFF111612);

  @override
  void initState() {
    super.initState();

    // ============================================================
    // 기존 질문 준비
    // ============================================================

    shuffledQuestions =
        List<Question>.from(questions);

    // ============================================================
    // 기존 첫 번째 질문 답변 랜덤 섞기
    // ============================================================

    _answerOrders = shuffledQuestions
        .map(
          (question) =>
              List<Answer>.from(question.answers)
                ..shuffle(Random()),
        )
        .toList();
  }

  // ============================================================
  // 다음 질문
  // ============================================================

  void nextQuestion() {
    if (_isFinishing ||
        !_selectedAnswers.containsKey(currentQuestion) ||
        currentQuestion >= shuffledQuestions.length - 1) {
      return;
    }

    setState(() {
      currentQuestion++;
    });
  }

  void previousQuestion() {
    if (_isFinishing || currentQuestion == 0) {
      return;
    }

    setState(() {
      currentQuestion--;
    });
  }

  // ============================================================
  // 지역 데이터 불러오기
  // ============================================================
  //
  // 기존 로직 그대로 유지
  // ============================================================

  Future<List<RegionVector>> loadRegions() async {
    final jsonString = await rootBundle.loadString(
      'assets/data/region_vectors_canonical.json',
    );

    final List<dynamic> jsonData =
        json.decode(jsonString);

    return jsonData
        .map(
          (json) => RegionVector.fromJson(
            json as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // ============================================================
  // 테스트 완료
  // ============================================================

  Future<void> finishTest() async {
    try {
      // ==========================================================
      // 1. 27개 유형 key 생성
      // ==========================================================

      final type = TypeMatcher.match(
        city: scoreManager.city,
        nature: scoreManager.nature,
        famous: scoreManager.famous,
        hidden: scoreManager.hidden,
        active: scoreManager.active,
        healing: scoreManager.healing,
      );

      // ==========================================================
      // 2. 유형 데이터
      // ==========================================================

      final result =
          ResultRepository.getResult(type);

      // ==========================================================
      // 3. 사용자 성향 벡터 생성
      // ==========================================================

      final userVector =
          UserVector.fromScore(
        cityScore: scoreManager.city,
        natureScore: scoreManager.nature,
        famousScore: scoreManager.famous,
        hiddenScore: scoreManager.hidden,
        activeScore: scoreManager.active,
        healingScore: scoreManager.healing,
      );

      // ==========================================================
      // 4. 지역 데이터 불러오기
      // ==========================================================

      final regions = await loadRegions();

      if (regions.isEmpty) {
        if (!mounted) {
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '추천 가능한 지역 데이터가 없습니다.',
            ),
          ),
        );

        return;
      }

      // ==========================================================
      // 5. 지역 추천
      // ==========================================================

      final recommendedRegion =
          await RecommendationEngine
              .recommendRandomRegion(
        userVector,
        regions,
      );

      // ==========================================================
      // 6. 현재 여행 성향 저장
      // ==========================================================

      await PersonalityStorage.savePersonality(
        personalityType: result.title,
        recommendedRegion:
            recommendedRegion.regionName,
      );

      // ==========================================================
      // 7. 결과 화면으로 이동
      // ==========================================================

      if (!mounted) {
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(
            personalityType: result.title,
            recommendedRegion:
                recommendedRegion.regionName,
          ),
        ),
      );
    } catch (e, stackTrace) {
      // ==========================================================
      // 기존 오류 처리 그대로 유지
      // ==========================================================

      debugPrint('');
      debugPrint(
        '==========================================',
      );
      debugPrint('여행 지역 추천 오류');
      debugPrint(
        '==========================================',
      );
      debugPrint(e.toString());
      debugPrint(stackTrace.toString());
      debugPrint('');

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '여행 지역을 추천하지 못했습니다.\n$e',
          ),
          duration:
              const Duration(seconds: 4),
        ),
      );
    }
  }

  // ============================================================
  // 답변 선택
  //
  // 점수 계산 및 기존 질문 진행 로직 그대로 유지
  // ============================================================

  void selectAnswer(Answer answer) {
    if (_isFinishing) return;

    setState(() {
      _selectedAnswers[currentQuestion] = answer;
    });

    if (currentQuestion ==
        shuffledQuestions.length - 1) {
      _submitTest();
    } else {
      nextQuestion();
    }
  }

  Future<void> _submitTest() async {
    if (_isFinishing ||
        _selectedAnswers.length !=
            shuffledQuestions.length) {
      return;
    }

    setState(() {
      _isFinishing = true;
    });

    try {
      scoreManager.reset();

      for (final answer in _selectedAnswers.values) {
        scoreManager.addScore(answer);
      }

      await finishTest();
    } finally {
      if (mounted) {
        setState(() {
          _isFinishing = false;
        });
      }
    }
  }

  // ============================================================
  // 웹 헤더
  // ============================================================

  Widget _buildHeader() {
    return SnobWebHeader(
      onHome: () {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const BottomNavigation(),
          ),
          (route) => false,
        );
      },
      actions: const [
        Text(
          '여행 성향 테스트',
          style: TextStyle(
            fontSize: 14,
            color: textColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 진행률
  // ============================================================

  Widget _buildProgressSection() {
    final total = shuffledQuestions.length;
    final progress =
        (currentQuestion + 1) / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '여행 성향 테스트',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: snobGreen,
              ),
            ),

            const Spacer(),

            SizedBox(
              width: 40,
              height: 40,
              child: currentQuestion > 0
                  ? IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: _isFinishing
                          ? null
                          : previousQuestion,
                      icon: const RotatedBox(
                        quarterTurns: 2,
                        child: Icon(
                          Icons.chevron_right,
                          size: 26,
                          color: snobGreen,
                        ),
                      ),
                      tooltip: '이전 질문',
                    )
                  : const SizedBox.shrink(),
            ),

            Text(
              '${currentQuestion + 1} / $total',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor:
                const Color(0xFFE1E8E2),
            valueColor:
                const AlwaysStoppedAnimation<Color>(
              snobGreen,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 질문 영역
  // ============================================================

  Widget _buildQuestion(
    Question question,
    bool isDesktop,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question.question,
          style: TextStyle(
            fontSize: isDesktop ? 36 : 26,
            height: 1.35,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: -0.8,
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          '나에게 더 가까운 여행 방식을 선택해 주세요.',
          style: TextStyle(
            fontSize: 15,
            height: 1.6,
            color: Color(0xFF69736C),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 답변 선택 버튼
  // ============================================================

  Widget _buildAnswerCard(
    Answer answer,
    int index,
  ) {
    final isSelected =
        _selectedAnswers[currentQuestion] == answer;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {
          selectAnswer(answer);
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: isSelected
              ? const Color(0xFFEAF2EC)
              : Colors.white,
          foregroundColor: textColor,
          minimumSize: const Size(0, 68),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          alignment: Alignment.centerLeft,
          side: BorderSide(
            color: isSelected
                ? snobGreen
                : const Color(0xFFDCE3DE),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Row(
          children: [
            Text(
              '${index + 1}.',
              style: const TextStyle(
                fontSize: 15,
                color: snobGreen,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Text(
                answer.text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                  height: 1.5,
                ),
              ),
            ),

            const SizedBox(width: 12),

            const Icon(
              Icons.chevron_right,
              size: 20,
              color: snobGreen,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 답변 목록
  // ============================================================
  Widget _buildAnswers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...shuffledAnswers.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(
              bottom: 12,
            ),
            child: _buildAnswerCard(
              entry.value,
              entry.key,
            ),
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          '답변을 선택하면 다음 질문으로 이동합니다.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF69736C),
          ),
        ),
      ],
    );
  }
  // ============================================================
  // 반응형 화면
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final Question question =
        shuffledQuestions[currentQuestion];

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isDesktop =
                      constraints.maxWidth >= 900;

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 32 : 20,
                      vertical: isDesktop ? 64 : 28,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 1120,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            _buildProgressSection(),

                            SizedBox(
                              height: isDesktop ? 64 : 32,
                            ),

                            if (isDesktop)
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildQuestion(
                                      question,
                                      true,
                                    ),
                                  ),

                                  const SizedBox(width: 64),

                                  Expanded(
                                    child: _buildAnswers(),
                                  ),
                                ],
                              )
                            else ...[
                              _buildQuestion(
                                question,
                                false,
                              ),

                              const SizedBox(height: 28),

                              _buildAnswers(),
                            ],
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
    );
  }
}
