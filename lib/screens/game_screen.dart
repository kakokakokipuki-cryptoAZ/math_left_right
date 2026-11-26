import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import '../models/game_item.dart';
import '../models/grade_level.dart';
import '../models/math_question.dart';
import '../services/question_generator.dart';
import '../widgets/arcade_effects.dart';
import '../widgets/math_expression_view.dart';

/// ハイスピード2択バトル画面
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.progress,
    required this.grade,
    required this.stage,
    required this.activeItems,
  });

  final PlayerProgress progress;
  final GradeLevel grade;
  final int stage;
  final Set<GameItemType> activeItems;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int targetCorrectCount = 10;
  static const double baseTimeSeconds = 30.0;
  static const double penaltySeconds = 3.0;

  AppStrings get strings => widget.progress.strings;

  final QuestionGenerator _generator = QuestionGenerator();
  final Random _rng = Random();
  final GlobalKey _arenaKey = GlobalKey();
  final FocusNode _focusNode = FocusNode();

  late MathQuestion _currentQuestion;
  late double _maxSeconds;
  late double _remainingSeconds;
  late bool _hasShield;
  late bool _hasScoreBoost;

  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _correctCount = 0;
  int _wrongCount = 0;
  int _questionId = 0;
  int _popupCounter = 0;
  DateTime _questionShownAt = DateTime.now();

  bool _isGameOver = false;
  bool _inputLocked = false;
  StageResult? _result;

  // 演出ステート
  AnswerSide? _lastTappedSide;
  bool? _lastWasCorrect;
  String? _explanationBanner;
  bool _shieldTriggeredBanner = false;
  Timer? _bannerTimer;
  Timer? _tickTimer;
  Timer? _advanceTimer;

  final List<BurstParticle> _particles = [];
  final List<FloatingPopupData> _popups = [];

  late final AnimationController _shakeController;
  late final AnimationController _redFlashController;
  late final AnimationController _effectLoopController;

  @override
  void initState() {
    super.initState();

    final hasTimeExtend = widget.activeItems.contains(GameItemType.timeExtend);
    _maxSeconds = baseTimeSeconds + (hasTimeExtend ? 5.0 : 0.0);
    _remainingSeconds = _maxSeconds;
    _hasShield = widget.activeItems.contains(GameItemType.shield);
    _hasScoreBoost = widget.activeItems.contains(GameItemType.scoreBoost);

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _redFlashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _effectLoopController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    _loadNextQuestion();
    _startTimer();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _bannerTimer?.cancel();
    _advanceTimer?.cancel();
    _shakeController.dispose();
    _redFlashController.dispose();
    _effectLoopController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTimer() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted || _isGameOver) return;
      setState(() {
        _remainingSeconds = max(0.0, _remainingSeconds - 0.05);
        _pruneEffects();
        if (_remainingSeconds <= 0.0) {
          _finishStage(cleared: false);
        }
      });
    });
  }

  void _loadNextQuestion() {
    _currentQuestion = _generator.generate(widget.grade, widget.stage);
    _questionId++;
    _questionShownAt = DateTime.now();
    _lastTappedSide = null;
    _lastWasCorrect = null;
  }

  void _pruneEffects() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _particles.removeWhere((p) => now - p.createdAtMs > ParticleBurstPainter.lifeMs);
    _popups.removeWhere((p) => now - p.createdAtMs > 850);
  }

  Offset _localPositionForSide(AnswerSide side, Offset? globalTap) {
    final arenaBox = _arenaKey.currentContext?.findRenderObject() as RenderBox?;
    if (arenaBox == null) return const Offset(180, 320);

    if (globalTap != null) {
      return arenaBox.globalToLocal(globalTap);
    }

    final size = arenaBox.size;
    return Offset(
      side == AnswerSide.left ? size.width * 0.25 : size.width * 0.75,
      size.height * 0.52,
    );
  }

  int _comboPoints(int nextCombo) {
    if (nextCombo <= 1) return 100;
    if (nextCombo == 2) return 200;
    if (nextCombo == 3) return 300;
    if (nextCombo == 4) return 500;
    if (nextCombo <= 7) return 1000; // FEVER ×2
    if (nextCombo <= 9) return 1500; // HYPER ×3
    return 2000; // GODLIKE ×4
  }

  String? _feverLabel(int combo) {
    if (combo == 5) return '🔥 FEVER ×2!';
    if (combo == 8) return '⚡ HYPER ×3!';
    if (combo >= 10) return '👑 GODLIKE ×4!';
    if (combo >= 5) return 'FEVER ×${combo >= 8 ? 3 : 2}!';
    return null;
  }

  void _handleAnswer(AnswerSide side, {Offset? globalPosition}) {
    if (_isGameOver || _inputLocked) return;

    final origin = _localPositionForSide(side, globalPosition);
    final isCorrect = _currentQuestion.isCorrect(side);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (isCorrect) {
      HapticFeedback.mediumImpact();
      final elapsedMs = DateTime.now().difference(_questionShownAt).inMilliseconds;
      final isQuick = elapsedMs < 1300;

      final nextCombo = _combo + 1;
      var gained = _comboPoints(nextCombo) + (isQuick ? 50 : 0);
      if (_hasScoreBoost) {
        gained *= 2;
      }

      if (nextCombo == 5 || nextCombo == 8 || nextCombo == 10) {
        HapticFeedback.heavyImpact();
      }

      _spawnParticles(
        origin,
        nextCombo >= 5
            ? const [Color(0xFFFFD60A), Color(0xFFFF2E93), Color(0xFF00F5D4)]
            : [widget.grade.accentColor, const Color(0xFF00F5D4), Colors.white],
      );

      final fever = _feverLabel(nextCombo);
      _popups.add(
        FloatingPopupData(
          id: ++_popupCounter,
          origin: origin,
          text: '+$gained',
          subText: fever ?? (isQuick ? 'QUICK!' : null),
          color: nextCombo >= 5
              ? const Color(0xFFFFD60A)
              : const Color(0xFF00F5D4),
          createdAtMs: nowMs,
          isBig: nextCombo >= 5,
        ),
      );

      _shakeController.forward(from: 0);

      setState(() {
        _combo = nextCombo;
        if (_combo > _maxCombo) _maxCombo = _combo;
        _score += gained;
        _correctCount++;
        _lastTappedSide = side;
        _lastWasCorrect = true;
        _inputLocked = true;
      });

      if (_correctCount >= targetCorrectCount) {
        _advanceTimer = Timer(const Duration(milliseconds: 140), () {
          if (mounted && !_isGameOver) {
            _finishStage(cleared: true);
          }
        });
      } else {
        _advanceTimer = Timer(const Duration(milliseconds: 110), () {
          if (mounted && !_isGameOver) {
            setState(() {
              _loadNextQuestion();
              _inputLocked = false;
            });
          }
        });
      }
    } else {
      // 不正解時の処理
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0);
      _redFlashController.forward(from: 0);

      final shieldSaved = _hasShield;
      if (shieldSaved) {
        _hasShield = false;
        _popups.add(
          FloatingPopupData(
            id: ++_popupCounter,
            origin: origin,
            text: 'SHIELD!',
            subText: 'コンボ維持',
            color: const Color(0xFF00BBF9),
            createdAtMs: nowMs,
            isBig: true,
          ),
        );
      } else {
        _popups.add(
          FloatingPopupData(
            id: ++_popupCounter,
            origin: origin,
            text: '-3.0s',
            subText: _combo > 0 ? 'COMBO RESET' : null,
            color: const Color(0xFFFF1744),
            createdAtMs: nowMs,
            isBig: true,
          ),
        );
      }

      _showExplanation(
        _currentQuestion.explanation,
        shieldSaved: shieldSaved,
      );

      setState(() {
        _wrongCount++;
        if (!shieldSaved) {
          _combo = 0;
          _remainingSeconds = max(0.0, _remainingSeconds - penaltySeconds);
        }
        _lastTappedSide = side;
        _lastWasCorrect = false;
        _inputLocked = true;
      });

      if (_remainingSeconds <= 0.0) {
        _finishStage(cleared: false);
        return;
      }

      _advanceTimer = Timer(const Duration(milliseconds: 240), () {
        if (mounted && !_isGameOver) {
          setState(() {
            _loadNextQuestion();
            _inputLocked = false;
          });
        }
      });
    }
  }

  void _spawnParticles(Offset origin, List<Color> palette) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 18; i++) {
      final angle = (_rng.nextDouble() * 2 * pi);
      final speed = 60 + _rng.nextDouble() * 140;
      _particles.add(
        BurstParticle(
          origin: origin,
          angle: angle,
          speed: speed,
          radius: 2.5 + _rng.nextDouble() * 3.5,
          color: palette[i % palette.length],
          createdAtMs: nowMs,
        ),
      );
    }
  }

  void _showExplanation(String text, {required bool shieldSaved}) {
    _bannerTimer?.cancel();
    setState(() {
      _explanationBanner = text;
      _shieldTriggeredBanner = shieldSaved;
    });
    _bannerTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) {
        setState(() {
          _explanationBanner = null;
          _shieldTriggeredBanner = false;
        });
      }
    });
  }

  void _finishStage({required bool cleared}) {
    if (_isGameOver) return;
    _tickTimer?.cancel();
    _advanceTimer?.cancel();

    final result = widget.progress.recordStageEnd(
      grade: widget.grade,
      stage: widget.stage,
      cleared: cleared,
      score: _score,
      correctCount: _correctCount,
      wrongCount: _wrongCount,
      maxCombo: _maxCombo,
      remainingSeconds: _remainingSeconds,
    );

    setState(() {
      _isGameOver = true;
      _inputLocked = true;
      _result = result;
    });
  }

  void _restartStage({required int nextStage}) {
    final activeItems = widget.progress.consumeEquippedForRun();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => GameScreen(
          progress: widget.progress,
          grade: widget.grade,
          stage: nextStage,
          activeItems: activeItems,
        ),
        transitionsBuilder: (_, anim, _, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFever = _combo >= 5;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
            event.logicalKey == LogicalKeyboardKey.keyA) {
          _handleAnswer(AnswerSide.left);
        } else if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
            event.logicalKey == LogicalKeyboardKey.keyD) {
          _handleAnswer(AnswerSide.right);
        }
      },
      child: Scaffold(
        body: Stack(
          key: _arenaKey,
          children: [
            // 動的サイバー背景
            NeonGridBackground(
              accentColor: widget.grade.accentColor,
              isFever: isFever,
              child: SafeArea(
                child: ShakeContainer(
                  animation: _shakeController,
                  intensity: _lastWasCorrect == false ? 12.0 : 5.5,
                  child: Column(
                    children: [
                      _buildTopHud(isFever),
                      const SizedBox(height: 8),
                      _buildProgressAndTimer(),
                      const SizedBox(height: 12),
                      _buildPromptBanner(),
                      const SizedBox(height: 12),
                      Expanded(child: _buildCardsArena()),
                      _buildExplanationArea(),
                    ],
                  ),
                ),
              ),
            ),

            // パーティクル＆フローティングテキスト演出レイヤー
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _effectLoopController,
                  builder: (context, _) {
                    final nowMs = DateTime.now().millisecondsSinceEpoch;
                    return Stack(
                      children: [
                        CustomPaint(
                          size: Size.infinite,
                          painter: ParticleBurstPainter(
                            particles: _particles,
                            nowMs: nowMs,
                          ),
                        ),
                        ..._popups.map((p) => _buildFloatingPopup(p, nowMs)),
                      ],
                    );
                  },
                ),
              ),
            ),

            // 不正解時の赤フラッシュオーバーレイ
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _redFlashController,
                  builder: (context, _) {
                    final v = _redFlashController.value;
                    if (v <= 0 || v >= 1) return const SizedBox.shrink();
                    final alpha = (1.0 - v) * 0.34;
                    return Container(
                      color: const Color(0xFFFF1744).withValues(alpha: alpha),
                    );
                  },
                ),
              ),
            ),

            // クリア / タイムアップ結果モーダル
            if (_isGameOver && _result != null) _buildResultOverlay(_result!),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingPopup(FloatingPopupData p, int nowMs) {
    final elapsed = nowMs - p.createdAtMs;
    if (elapsed < 0 || elapsed > 850) return const SizedBox.shrink();
    final t = elapsed / 850.0;
    final yOffset = -95.0 * Curves.easeOutCubic.transform(t);
    final opacity = t < 0.65 ? 1.0 : (1.0 - (t - 0.65) / 0.35).clamp(0.0, 1.0);
    final scale = t < 0.2
        ? 0.7 + (t / 0.2) * 0.55
        : 1.25 - (t - 0.2) * 0.25;

    return Positioned(
      left: p.origin.dx - 80,
      top: p.origin.dy - 26 + yOffset,
      width: 160,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.subText != null)
                Text(
                  p.subText!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: p.isBig ? 14 : 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: p.color, blurRadius: 10),
                    ],
                  ),
                ),
              Text(
                p.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: p.isBig ? 28 : 22,
                  fontWeight: FontWeight.w900,
                  color: p.color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  shadows: [
                    Shadow(color: Colors.black.withValues(alpha: 0.9), blurRadius: 6),
                    Shadow(color: p.color, blurRadius: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud(bool isFever) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.grade.shortLabel} STAGE ${widget.stage}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: widget.grade.accentColor,
                ),
              ),
              Row(
                children: [
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'PTS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          // 装備アイテムステータス
          if (_hasShield)
            _hudMiniBadge(
              icon: Icons.shield_rounded,
              label: 'SHIELD',
              color: const Color(0xFF00BBF9),
            ),
          if (_hasScoreBoost) ...[
            const SizedBox(width: 6),
            _hudMiniBadge(
              icon: Icons.bolt_rounded,
              label: '×2',
              color: const Color(0xFFFFD60A),
            ),
          ],
          const SizedBox(width: 8),
          // コンボ＆FEVERバッジ
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: isFever
                  ? const LinearGradient(
                      colors: [Color(0xFFFF2E93), Color(0xFFFFD60A)],
                    )
                  : null,
              color: isFever ? null : Colors.white.withValues(alpha: 0.08),
              border: Border.all(
                color: isFever
                    ? Colors.white.withValues(alpha: 0.7)
                    : Colors.white.withValues(alpha: 0.16),
              ),
              boxShadow: isFever
                  ? [
                      BoxShadow(
                        color: const Color(0xFFFF2E93).withValues(alpha: 0.5),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              children: [
                Text(
                  '$_combo COMBO',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: isFever ? const Color(0xFF070913) : Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (isFever)
                  Text(
                    _combo >= 10
                        ? 'GODLIKE ×4'
                        : _combo >= 8
                            ? 'HYPER ×3'
                            : 'FEVER ×2',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF070913),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hudMiniBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressAndTimer() {
    final timeRatio = (_remainingSeconds / _maxSeconds).clamp(0.0, 1.0);
    final isUrgent = _remainingSeconds <= 6.0;
    final timerColor = _remainingSeconds <= 5.0
        ? const Color(0xFFFF1744)
        : _remainingSeconds <= 10.0
            ? const Color(0xFFFFD60A)
            : const Color(0xFF00F5D4);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // 10問突破プログレスピップ
          Row(
            children: List.generate(targetCorrectCount, (index) {
              final done = index < _correctCount;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: done
                        ? widget.grade.accentColor
                        : Colors.white.withValues(alpha: 0.12),
                    boxShadow: done
                        ? [
                            BoxShadow(
                              color: widget.grade.accentColor.withValues(alpha: 0.6),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          // 制限時間バー + 秒数
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: timeRatio,
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${_remainingSeconds.toStringAsFixed(1)}s',
                style: TextStyle(
                  fontSize: isUrgent ? 17 : 15,
                  fontWeight: FontWeight.w900,
                  color: timerColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPromptBanner() {
    final isCompare = _currentQuestion.mode == QuestionMode.compareLarger;
    final badgeColor =
        isCompare ? const Color(0xFF00F5D4) : const Color(0xFFFFD60A);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: badgeColor.withValues(alpha: 0.12),
        border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _currentQuestion.topicTag,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: Color(0xFF070913),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              _currentQuestion.prompt,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsArena() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 110),
        transitionBuilder: (child, anim) {
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
              child: child,
            ),
          );
        },
        child: Row(
          key: ValueKey(_questionId),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildChoiceCard(
                side: AnswerSide.left,
                label: 'LEFT',
                expression: _currentQuestion.leftExpr,
                neonColor: const Color(0xFF00F5D4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF131932),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _buildChoiceCard(
                side: AnswerSide.right,
                label: 'RIGHT',
                expression: _currentQuestion.rightExpr,
                neonColor: const Color(0xFFFF2E93),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceCard({
    required AnswerSide side,
    required String label,
    required String expression,
    required Color neonColor,
  }) {
    final wasTapped = _lastTappedSide == side;
    Color borderColor = neonColor.withValues(alpha: 0.55);
    Color bgColor = const Color(0xFF10162B);
    if (wasTapped && _lastWasCorrect == true) {
      borderColor = const Color(0xFF38E54D);
      bgColor = const Color(0xFF38E54D).withValues(alpha: 0.22);
    } else if (wasTapped && _lastWasCorrect == false) {
      borderColor = const Color(0xFFFF1744);
      bgColor = const Color(0xFFFF1744).withValues(alpha: 0.22);
    }

    return GestureDetector(
      onTapDown: (details) => _handleAnswer(
        side,
        globalPosition: details.globalPosition,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: bgColor,
          border: Border.all(color: borderColor, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.24),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          children: [
            Align(
              alignment: side == AnswerSide.left
                  ? Alignment.topLeft
                  : Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: neonColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: neonColor,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: MathExpressionView(
                  expression: expression,
                  fontSize: 28,
                  color: Colors.white,
                  accentColor: neonColor,
                ),
              ),
            ),
            Text(
              side == AnswerSide.left ? '◀ タップ' : 'タップ ▶',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExplanationArea() {
    return SizedBox(
      height: 76,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _explanationBanner == null
            ? Center(
                child: Text(
                  'あと ${targetCorrectCount - _correctCount} 問でステージクリア！',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              )
            : Container(
                key: ValueKey(_explanationBanner),
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: (_shieldTriggeredBanner
                          ? const Color(0xFF00BBF9)
                          : const Color(0xFFFF1744))
                      .withValues(alpha: 0.18),
                  border: Border.all(
                    color: _shieldTriggeredBanner
                        ? const Color(0xFF00BBF9)
                        : const Color(0xFFFF1744),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _shieldTriggeredBanner
                          ? Icons.shield_rounded
                          : Icons.info_outline_rounded,
                      color: _shieldTriggeredBanner
                          ? const Color(0xFF00BBF9)
                          : const Color(0xFFFF6B6B),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _explanationBanner!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildResultOverlay(StageResult result) {
    final accent = result.cleared
        ? widget.grade.accentColor
        : const Color(0xFFFF1744);
    final hasNextStage =
        result.cleared && result.stage < GradeLevel.stagesPerGrade;

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: const Color(0xFF10152B),
            border: Border.all(color: accent, width: 2),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.4),
                blurRadius: 28,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                result.cleared ? 'STAGE CLEAR!' : 'TIME UP!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${result.grade.title} STAGE ${result.stage}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
              if (result.cleared) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final filled = i < result.stars;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        filled ? Icons.star_rounded : Icons.star_border_rounded,
                        size: 38,
                        color: filled
                            ? const Color(0xFFFFD60A)
                            : Colors.white24,
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 16),
              _resultStatRow('SCORE', '${result.score}', highlight: result.isNewBest),
              _resultStatRow('MAX COMBO', '${result.maxCombo}'),
              _resultStatRow(
                '残り時間',
                '${result.remainingSeconds.toStringAsFixed(1)}s',
              ),
              _resultStatRow(
                '獲得コイン',
                '+${result.coinsEarned} 🪙',
                valueColor: const Color(0xFFFFD60A),
              ),
              const SizedBox(height: 20),
              if (hasNextStage)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.progress.selectStage(result.grade, result.stage + 1);
                      _restartStage(nextStage: result.stage + 1);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.grade.accentColor,
                      foregroundColor: const Color(0xFF070913),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'NEXT STAGE (${result.stage + 1}) ▶',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        strings.stageSelectBtn,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _restartStage(nextStage: result.stage),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        strings.retryBtn,
                        style: const TextStyle(fontWeight: FontWeight.w800),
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

  Widget _resultStatRow(
    String label,
    String value, {
    bool highlight = false,
    Color valueColor = Colors.white,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white54,
            ),
          ),
          Row(
            children: [
              if (highlight)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF2E93),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'NEW BEST!',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
