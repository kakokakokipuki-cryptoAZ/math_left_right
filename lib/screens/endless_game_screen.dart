import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_item.dart';
import '../models/grade_level.dart';
import '../models/math_question.dart';
import '../services/question_generator.dart';
import '../widgets/arcade_effects.dart';
import '../widgets/math_expression_view.dart';

/// 小学5年→高校3年へ段階昇格し、その後エンドレスに突入するサバイバルモード
/// 1問あたりの制限時間：小学 5秒 / 中学 8秒 / 高校 14秒 / エンドレス漸減
class EndlessGameScreen extends StatefulWidget {
  const EndlessGameScreen({
    super.key,
    required this.progress,
    required this.activeItems,
  });

  final PlayerProgress progress;
  final Set<GameItemType> activeItems;

  @override
  State<EndlessGameScreen> createState() => _EndlessGameScreenState();
}

class _EndlessGameScreenState extends State<EndlessGameScreen>
    with TickerProviderStateMixin {
  static const int questionsPerGrade = 3; // 3問×8学年 = 24問突破で∞ENDLESS突入
  static const int maxLives = 3;

  final QuestionGenerator _generator = QuestionGenerator();
  final Random _rng = Random();
  final GlobalKey _arenaKey = GlobalKey();
  final FocusNode _focusNode = FocusNode();

  late MathQuestion _currentQuestion;
  late GradeLevel _activeGrade;
  late double _questionTimeLimit;
  late double _remainingSeconds;
  late bool _hasShield;
  late bool _hasScoreBoost;
  late bool _hasTimeExtend;
  late int _initialBestScore;

  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _correctCount = 0;
  int _lives = maxLives;
  int _tierIndex = 0; // 0..7 = 小5..高3, 8 = ∞ENDLESS
  int _questionId = 0;
  int _popupCounter = 0;
  DateTime _questionShownAt = DateTime.now();

  bool _isGameOver = false;
  bool _inputLocked = false;
  bool _timeExpired = false;
  EndlessResult? _result;

  AnswerSide? _lastTappedSide;
  bool? _lastWasCorrect;
  String? _explanationBanner;
  bool _shieldTriggeredBanner = false;
  String? _rankUpBanner;
  Timer? _bannerTimer;
  Timer? _rankUpTimer;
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
    _hasShield = widget.activeItems.contains(GameItemType.shield);
    _hasScoreBoost = widget.activeItems.contains(GameItemType.scoreBoost);
    _hasTimeExtend = widget.activeItems.contains(GameItemType.timeExtend);
    _initialBestScore = widget.progress.endlessBestScore;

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

    _setupQuestionForProgress(isInitial: true);
    _startTimer();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _bannerTimer?.cancel();
    _rankUpTimer?.cancel();
    _advanceTimer?.cancel();
    _shakeController.dispose();
    _redFlashController.dispose();
    _effectLoopController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _isEndlessZone => _tierIndex >= GradeLevel.values.length;

  Color get _themeAccent =>
      _isEndlessZone ? const Color(0xFFFFD60A) : _activeGrade.accentColor;

  void _setupQuestionForProgress({bool isInitial = false}) {
    final prevTier = _tierIndex;
    final nextTier = (_correctCount ~/ questionsPerGrade)
        .clamp(0, GradeLevel.values.length);
    _tierIndex = nextTier;

    if (nextTier < GradeLevel.values.length) {
      _activeGrade = GradeLevel.values[nextTier];
      final withinGrade = _correctCount % questionsPerGrade;
      final stage = (20 + withinGrade * 32).clamp(1, 100);
      _currentQuestion = _generator.generate(_activeGrade, stage);
      _questionTimeLimit =
          _activeGrade.endlessSecondsPerQuestion + (_hasTimeExtend ? 2.0 : 0.0);
    } else {
      // ∞ ENDLESS突入：高1〜高3（特に高3中心）の難問ミックス＆時間漸減加速
      final endlessSteps = _correctCount - (GradeLevel.values.length * questionsPerGrade);
      final pool = [
        GradeLevel.high3,
        GradeLevel.high3,
        GradeLevel.high2,
        GradeLevel.high1,
        GradeLevel.junior3,
      ];
      _activeGrade = pool[_rng.nextInt(pool.length)];
      final stage = (70 + endlessSteps * 2).clamp(70, 100);
      _currentQuestion = _generator.generate(_activeGrade, stage);

      final speedPenalty = (endlessSteps ~/ 3) * 0.5;
      final baseEndlessTime = max(6.0, 14.0 - speedPenalty);
      _questionTimeLimit = baseEndlessTime + (_hasTimeExtend ? 2.0 : 0.0);
    }

    _remainingSeconds = _questionTimeLimit;
    _questionId++;
    _questionShownAt = DateTime.now();
    _lastTappedSide = null;
    _lastWasCorrect = null;

    if (!isInitial && nextTier > prevTier) {
      _triggerRankUpBanner(nextTier);
    }
  }

  void _triggerRankUpBanner(int tier) {
    _rankUpTimer?.cancel();
    HapticFeedback.heavyImpact();

    final String msg;
    if (tier >= GradeLevel.values.length) {
      msg = '👑 ∞ ENDLESS 突入！倍率×3.0〜 制限時間加速！';
    } else {
      final g = GradeLevel.values[tier];
      final sec = g.endlessSecondsPerQuestion.toInt();
      msg = '🔥 LEVEL UP! ${g.title}（制限時間 $sec秒）';
    }

    setState(() {
      _rankUpBanner = msg;
    });
    _rankUpTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() => _rankUpBanner = null);
      }
    });
  }

  void _startTimer() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _isGameOver) return;
      setState(() {
        _remainingSeconds = max(0.0, _remainingSeconds - 0.05);
        _pruneEffects();
        if (_remainingSeconds <= 0.0) {
          _finishRun(timeExpired: true);
        }
      });
    });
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

  double _gradeScoreMultiplier() {
    if (_isEndlessZone) {
      final endlessSteps =
          _correctCount - (GradeLevel.values.length * questionsPerGrade);
      return 3.0 + (endlessSteps ~/ 6) * 0.5;
    }
    if (_tierIndex >= 5) return 2.0; // 高校
    if (_tierIndex >= 2) return 1.5; // 中学
    return 1.0; // 小学
  }

  int _comboBasePoints(int nextCombo) {
    if (nextCombo <= 1) return 100;
    if (nextCombo == 2) return 200;
    if (nextCombo == 3) return 300;
    if (nextCombo == 4) return 500;
    if (nextCombo <= 7) return 1000;
    if (nextCombo <= 9) return 1500;
    return 2000;
  }

  void _handleAnswer(AnswerSide side, {Offset? globalPosition}) {
    if (_isGameOver || _inputLocked) return;

    final origin = _localPositionForSide(side, globalPosition);
    final isCorrect = _currentQuestion.isCorrect(side);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (isCorrect) {
      HapticFeedback.mediumImpact();
      final elapsedMs = DateTime.now().difference(_questionShownAt).inMilliseconds;
      final isQuick = elapsedMs < 1500;
      final nextCombo = _combo + 1;

      var gained = ((_comboBasePoints(nextCombo) + (isQuick ? 50 : 0)) *
              _gradeScoreMultiplier())
          .round();
      if (_hasScoreBoost) {
        gained *= 2;
      }

      if (nextCombo == 5 || nextCombo == 8 || nextCombo == 10) {
        HapticFeedback.heavyImpact();
      }

      _spawnParticles(
        origin,
        _isEndlessZone || nextCombo >= 5
            ? const [Color(0xFFFFD60A), Color(0xFFFF2E93), Color(0xFF00F5D4)]
            : [_themeAccent, const Color(0xFF00F5D4), Colors.white],
      );

      final subText = nextCombo >= 5
          ? (_isEndlessZone ? '∞ FEVER!' : '🔥 FEVER!')
          : (isQuick ? 'QUICK!' : null);

      _popups.add(
        FloatingPopupData(
          id: ++_popupCounter,
          origin: origin,
          text: '+$gained',
          subText: subText,
          color: _isEndlessZone || nextCombo >= 5
              ? const Color(0xFFFFD60A)
              : const Color(0xFF00F5D4),
          createdAtMs: nowMs,
          isBig: nextCombo >= 5 || _isEndlessZone,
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

      _advanceTimer = Timer(const Duration(milliseconds: 110), () {
        if (mounted && !_isGameOver) {
          setState(() {
            _setupQuestionForProgress();
            _inputLocked = false;
          });
        }
      });
    } else {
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
            subText: 'ライフ＆コンボ維持',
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
            text: 'MISS -1❤️',
            subText: _combo > 0 ? 'COMBO RESET' : null,
            color: const Color(0xFFFF1744),
            createdAtMs: nowMs,
            isBig: true,
          ),
        );
      }

      _showExplanation(_currentQuestion.explanation, shieldSaved: shieldSaved);

      setState(() {
        if (!shieldSaved) {
          _combo = 0;
          _lives = max(0, _lives - 1);
        }
        _lastTappedSide = side;
        _lastWasCorrect = false;
        _inputLocked = true;
      });

      if (_lives <= 0) {
        _advanceTimer = Timer(const Duration(milliseconds: 220), () {
          if (mounted && !_isGameOver) {
            _finishRun(timeExpired: false);
          }
        });
        return;
      }

      _advanceTimer = Timer(const Duration(milliseconds: 240), () {
        if (mounted && !_isGameOver) {
          setState(() {
            _setupQuestionForProgress();
            _inputLocked = false;
          });
        }
      });
    }
  }

  void _spawnParticles(Offset origin, List<Color> palette) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 18; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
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
    _bannerTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) {
        setState(() {
          _explanationBanner = null;
          _shieldTriggeredBanner = false;
        });
      }
    });
  }

  void _finishRun({required bool timeExpired}) {
    if (_isGameOver) return;
    _tickTimer?.cancel();
    _advanceTimer?.cancel();

    final result = widget.progress.recordEndlessEnd(
      score: _score,
      correctCount: _correctCount,
      maxCombo: _maxCombo,
      reachedTierIndex: _tierIndex,
    );

    setState(() {
      _isGameOver = true;
      _inputLocked = true;
      _timeExpired = timeExpired;
      _result = result;
    });
  }

  void _retryEndless() {
    final activeItems = widget.progress.consumeEquippedForRun();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => EndlessGameScreen(
          progress: widget.progress,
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
    final isFever = _combo >= 5 || _isEndlessZone;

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
            NeonGridBackground(
              accentColor: _themeAccent,
              isFever: isFever,
              child: SafeArea(
                child: ShakeContainer(
                  animation: _shakeController,
                  intensity: _lastWasCorrect == false ? 12.0 : 5.5,
                  child: Column(
                    children: [
                      _buildTopHud(isFever),
                      const SizedBox(height: 8),
                      _buildLadderAndTimer(),
                      const SizedBox(height: 10),
                      _buildPromptBanner(),
                      const SizedBox(height: 10),
                      Expanded(child: _buildCardsArena()),
                      _buildExplanationArea(),
                    ],
                  ),
                ),
              ),
            ),

            // パーティクル＆フローティングテキスト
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

            // 赤フラッシュ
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
                    shadows: [Shadow(color: p.color, blurRadius: 10)],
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
    final isNewBestLive = _score > _initialBestScore && _score > 0;
    final displayedBest = max(_score, _initialBestScore);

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
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _isEndlessZone
                          ? '∞ ENDLESS (${_activeGrade.shortLabel})'
                          : '${_activeGrade.title} (${_questionTimeLimit.toStringAsFixed(0)}秒/問)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: _themeAccent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (_hasShield)
                      const Icon(
                        Icons.shield_rounded,
                        size: 13,
                        color: Color(0xFF00BBF9),
                      ),
                    if (_hasScoreBoost)
                      const Padding(
                        padding: EdgeInsets.only(left: 3),
                        child: Text(
                          '×2',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFD60A),
                          ),
                        ),
                      ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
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
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isNewBestLive ? '👑 NEW BEST!' : 'BEST $displayedBest',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: isNewBestLive
                              ? const Color(0xFFFFD60A)
                              : Colors.white54,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // ライフ表示
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(maxLives, (i) {
              final alive = i < _lives;
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 17,
                  color: alive ? const Color(0xFFFF2E93) : Colors.white24,
                ),
              );
            }),
          ),
          const SizedBox(width: 8),
          // コンボバッジ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: isFever
                  ? const LinearGradient(
                      colors: [Color(0xFFFF2E93), Color(0xFFFFD60A)],
                    )
                  : null,
              color: isFever ? null : Colors.white.withValues(alpha: 0.08),
              border: Border.all(
                color: isFever
                    ? Colors.white.withValues(alpha: 0.65)
                    : Colors.white.withValues(alpha: 0.16),
              ),
            ),
            child: Text(
              '$_combo COMBO',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: isFever ? const Color(0xFF070913) : Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLadderAndTimer() {
    final timeRatio = (_remainingSeconds / _questionTimeLimit).clamp(0.0, 1.0);
    final timerColor = _remainingSeconds <= 2.5
        ? const Color(0xFFFF1744)
        : _remainingSeconds <= 4.5
            ? const Color(0xFFFFD60A)
            : _themeAccent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // 小5→高3→∞ 昇格ロード
          Row(
            children: [
              ...List.generate(GradeLevel.values.length, (idx) {
                final g = GradeLevel.values[idx];
                final passed = idx < _tierIndex;
                final current = idx == _tierIndex;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: current
                          ? g.accentColor
                          : passed
                              ? g.accentColor.withValues(alpha: 0.28)
                              : Colors.white.withValues(alpha: 0.08),
                    ),
                    child: Text(
                      g.shortLabel,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: current
                            ? const Color(0xFF070913)
                            : passed
                                ? g.accentColor
                                : Colors.white38,
                      ),
                    ),
                  ),
                );
              }),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: _isEndlessZone
                        ? const Color(0xFFFFD60A)
                        : Colors.white.withValues(alpha: 0.08),
                  ),
                  child: Text(
                    '∞',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: _isEndlessZone
                          ? const Color(0xFF070913)
                          : Colors.white38,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 1問ショットクロックバー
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
                  fontSize: 16,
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
    if (_rankUpBanner != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: [
              _themeAccent.withValues(alpha: 0.32),
              const Color(0xFFFF2E93).withValues(alpha: 0.24),
            ],
          ),
          border: Border.all(color: _themeAccent, width: 1.5),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _rankUpBanner!,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      );
    }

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
              '${_activeGrade.shortLabel}・${_currentQuestion.topicTag}',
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
                fontSize: 15.5,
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
    final nextAscension = _isEndlessZone
        ? '∞ エンドレス記録更新中！'
        : '次の学年まであと ${questionsPerGrade - (_correctCount % questionsPerGrade)} 問（現在 $_correctCount 問突破）';

    return SizedBox(
      height: 76,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: _explanationBanner == null
            ? Center(
                child: Text(
                  nextAscension,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.5),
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

  Widget _buildResultOverlay(EndlessResult result) {
    final accent = result.isNewRecord
        ? const Color(0xFFFFD60A)
        : const Color(0xFFFF2E93);

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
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
                _timeExpired ? 'TIME UP!' : 'GAME OVER',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '小5→高3 昇格エンドレス',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white60,
                ),
              ),
              const SizedBox(height: 16),
              _resultStatRow(
                'SCORE',
                '${result.score}',
                highlight: result.isNewRecord,
              ),
              _resultStatRow(
                'HIGH SCORE',
                '${result.bestScore}',
                valueColor: const Color(0xFFFFD60A),
              ),
              _resultStatRow('到達ランク', '${result.reachedLabel} (${result.correctCount}問)'),
              _resultStatRow('MAX COMBO', '${result.maxCombo}'),
              _resultStatRow(
                '獲得コイン',
                '+${result.coinsEarned} 🪙',
                valueColor: const Color(0xFFFFD60A),
              ),
              const SizedBox(height: 20),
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'ホームへ',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _retryEndless,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: const Color(0xFF070913),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'もう一度挑戦',
                        style: TextStyle(fontWeight: FontWeight.w900),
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
                    color: const Color(0xFFFFD60A),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'NEW RECORD!',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF070913),
                    ),
                  ),
                ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15.5,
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
