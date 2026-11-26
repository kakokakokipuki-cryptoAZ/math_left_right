import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import 'game_item.dart';

/// 小学5年〜高校3年までの全8学年レベル（各100ステージ＝計800ステージ）
enum GradeLevel {
  elem5(
    title: '小学5年',
    shortLabel: '小5',
    subtitle: 'Fraction and speed battle',
    accentColor: Color(0xFF00F5D4),
    secondaryColor: Color(0xFF00BBF9),
  ),
  elem6(
    title: '小学6年',
    shortLabel: '小6',
    subtitle: 'Fraction division and speed battle',
    accentColor: Color(0xFF00BBF9),
    secondaryColor: Color(0xFF4361EE),
  ),
  junior1(
    title: '中学1年',
    shortLabel: '中1',
    subtitle: '正負の数・累乗の引っ掛け',
    accentColor: Color(0xFF9B5DE5),
    secondaryColor: Color(0xFFF15BB5),
  ),
  junior2(
    title: '中学2年',
    shortLabel: '中2',
    subtitle: '指数法則・一次関数・確率',
    accentColor: Color(0xFFF15BB5),
    secondaryColor: Color(0xFFFF6B35),
  ),
  junior3(
    title: '中学3年',
    shortLabel: '中3',
    subtitle: '平方根・展開・因数分解',
    accentColor: Color(0xFFFF6B35),
    secondaryColor: Color(0xFFFFD60A),
  ),
  high1(
    title: '高校1年',
    shortLabel: '高1',
    subtitle: '3乗公式・大きな累乗・三角比',
    accentColor: Color(0xFFFFD60A),
    secondaryColor: Color(0xFFFF6B35),
  ),
  high2(
    title: '高校2年',
    shortLabel: '高2',
    subtitle: '対数・弧度法・数II微積',
    accentColor: Color(0xFF38E54D),
    secondaryColor: Color(0xFF00F5D4),
  ),
  high3(
    title: '高校3年',
    shortLabel: '高3',
    subtitle: '極限・定積分・数III公式',
    accentColor: Color(0xFFFF2E93),
    secondaryColor: Color(0xFF9B5DE5),
  );

  const GradeLevel({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.accentColor,
    required this.secondaryColor,
  });

  static const int stagesPerGrade = 100;
  static int get totalStages => GradeLevel.values.length * stagesPerGrade;

  final String title;
  final String shortLabel;
  final String subtitle;
  final Color accentColor;
  final Color secondaryColor;

  /// エンドレス昇格モードでの1問あたりの制限時間（小学5秒 / 中学8秒 / 高校14秒）
  double get endlessSecondsPerQuestion {
    switch (this) {
      case GradeLevel.elem5:
      case GradeLevel.elem6:
        return 5.0;
      case GradeLevel.junior1:
      case GradeLevel.junior2:
      case GradeLevel.junior3:
        return 8.0;
      case GradeLevel.high1:
      case GradeLevel.high2:
      case GradeLevel.high3:
        return 14.0;
    }
  }
}

/// エンドレス昇格モードの結果データ
class EndlessResult {
  const EndlessResult({
    required this.score,
    required this.bestScore,
    required this.correctCount,
    required this.maxCombo,
    required this.reachedTierIndex,
    required this.reachedLabel,
    required this.coinsEarned,
    required this.isNewRecord,
  });

  final int score;
  final int bestScore;
  final int correctCount;
  final int maxCombo;
  final int reachedTierIndex;
  final String reachedLabel;
  final int coinsEarned;
  final bool isNewRecord;
}

/// ステージクリア結果データ
class StageResult {
  const StageResult({
    required this.grade,
    required this.stage,
    required this.cleared,
    required this.score,
    required this.correctCount,
    required this.wrongCount,
    required this.maxCombo,
    required this.remainingSeconds,
    required this.stars,
    required this.coinsEarned,
    required this.isNewBest,
    required this.unlockedNextStage,
  });

  final GradeLevel grade;
  final int stage;
  final bool cleared;
  final int score;
  final int correctCount;
  final int wrongCount;
  final int maxCombo;
  final double remainingSeconds;
  final int stars;
  final int coinsEarned;
  final bool isNewBest;
  final bool unlockedNextStage;
}

/// 全800ステージの進捗・コイン・装備アイテムをローカル保存するストア
class PlayerProgress extends ChangeNotifier {
  static const String _prefsKey = 'math_left_right_progress_v1';
  static const int initialCoins = 150;

  int _coins = initialCoins;
  GradeLevel _selectedGrade = GradeLevel.elem5;
  final Map<GradeLevel, int> _selectedStages = {
    for (final g in GradeLevel.values) g: 1,
  };
  final Map<GradeLevel, int> _unlockedStages = {
    for (final g in GradeLevel.values) g: 1,
  };
  final Map<String, int> _stageStars = {};
  final Map<String, int> _stageBestScores = {};
  final Map<GameItemType, int> _itemInventory = {
    for (final item in GameItemType.values) item: 0,
  };
  final Set<GameItemType> _equippedItems = {};
  AppLanguage _language = AppLanguage.detectSystemDefault();
  int _endlessBestScore = 0;
  int _endlessBestCount = 0;
  int _endlessBestTierIndex = -1;

  int get coins => _coins;
  GradeLevel get selectedGrade => _selectedGrade;
  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  int get endlessBestScore => _endlessBestScore;
  int get endlessBestCount => _endlessBestCount;
  int get endlessBestTierIndex => _endlessBestTierIndex;

  String get endlessBestRankLabel {
    if (_endlessBestTierIndex < 0) return strings.unchallenged;
    if (_endlessBestTierIndex >= GradeLevel.values.length) {
      return '∞ ENDLESS';
    }
    return strings.gradeShort(GradeLevel.values[_endlessBestTierIndex]);
  }

  int selectedStageFor(GradeLevel grade) => _selectedStages[grade] ?? 1;

  int unlockedStageFor(GradeLevel grade) => _unlockedStages[grade] ?? 1;

  int starsFor(GradeLevel grade, int stage) =>
      _stageStars[_stageKey(grade, stage)] ?? 0;

  int bestScoreFor(GradeLevel grade, int stage) =>
      _stageBestScores[_stageKey(grade, stage)] ?? 0;

  int itemCount(GameItemType item) => _itemInventory[item] ?? 0;

  bool isEquipped(GameItemType item) =>
      _equippedItems.contains(item) && itemCount(item) > 0;

  Set<GameItemType> get equippedItems => _equippedItems
      .where((item) => itemCount(item) > 0)
      .toSet();

  int clearedCountFor(GradeLevel grade) {
    var count = 0;
    for (var s = 1; s <= GradeLevel.stagesPerGrade; s++) {
      if (starsFor(grade, s) > 0) count++;
    }
    return count;
  }

  int get totalClearedStages {
    var count = 0;
    for (final g in GradeLevel.values) {
      count += clearedCountFor(g);
    }
    return count;
  }

  static String _stageKey(GradeLevel grade, int stage) => '${grade.name}_$stage';

  /// 保存済みデータを読み込み（テストや初期化時に使用）
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _coins = (map['coins'] as num?)?.toInt() ?? initialCoins;

      final gradeName = map['selectedGrade'] as String?;
      if (gradeName != null) {
        _selectedGrade = GradeLevel.values.firstWhere(
          (g) => g.name == gradeName,
          orElse: () => GradeLevel.elem5,
        );
      }

      final unlocked = map['unlocked'] as Map<String, dynamic>?;
      if (unlocked != null) {
        for (final g in GradeLevel.values) {
          final v = (unlocked[g.name] as num?)?.toInt() ?? 1;
          _unlockedStages[g] = v.clamp(1, GradeLevel.stagesPerGrade);
        }
      }

      final selected = map['selectedStages'] as Map<String, dynamic>?;
      if (selected != null) {
        for (final g in GradeLevel.values) {
          final maxUnlocked = unlockedStageFor(g);
          final v = (selected[g.name] as num?)?.toInt() ?? 1;
          _selectedStages[g] = v.clamp(1, maxUnlocked);
        }
      }

      final stars = map['stars'] as Map<String, dynamic>?;
      if (stars != null) {
        _stageStars
          ..clear()
          ..addAll(stars.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      final bestScores = map['bestScores'] as Map<String, dynamic>?;
      if (bestScores != null) {
        _stageBestScores
          ..clear()
          ..addAll(bestScores.map((k, v) => MapEntry(k, (v as num).toInt())));
      }

      final inventory = map['inventory'] as Map<String, dynamic>?;
      if (inventory != null) {
        for (final item in GameItemType.values) {
          _itemInventory[item] = (inventory[item.id] as num?)?.toInt() ?? 0;
        }
      }

      final equipped = map['equipped'] as List<dynamic>?;
      if (equipped != null) {
        _equippedItems.clear();
        for (final id in equipped) {
          for (final item in GameItemType.values) {
            if (item.id == id && itemCount(item) > 0) {
              _equippedItems.add(item);
            }
          }
        }
      }

      final langCode = map['language'] as String?;
      if (langCode != null) {
        _language = AppLanguage.fromCode(langCode);
      }

      _endlessBestScore = (map['endlessBestScore'] as num?)?.toInt() ?? 0;
      _endlessBestCount = (map['endlessBestCount'] as num?)?.toInt() ?? 0;
      _endlessBestTierIndex =
          (map['endlessBestTierIndex'] as num?)?.toInt() ?? -1;

      notifyListeners();
    } catch (_) {
      // 破損時は安全に初期状態へフォールバック
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'coins': _coins,
      'language': _language.code,
      'selectedGrade': _selectedGrade.name,
      'unlocked': {
        for (final g in GradeLevel.values) g.name: unlockedStageFor(g),
      },
      'selectedStages': {
        for (final g in GradeLevel.values) g.name: selectedStageFor(g),
      },
      'stars': _stageStars,
      'bestScores': _stageBestScores,
      'inventory': {
        for (final item in GameItemType.values) item.id: itemCount(item),
      },
      'equipped': _equippedItems.map((e) => e.id).toList(),
      'endlessBestScore': _endlessBestScore,
      'endlessBestCount': _endlessBestCount,
      'endlessBestTierIndex': _endlessBestTierIndex,
    };
    await prefs.setString(_prefsKey, jsonEncode(payload));
  }

  void selectLanguage(AppLanguage language) {
    if (_language == language) return;
    _language = language;
    notifyListeners();
    _save();
  }

  void selectGrade(GradeLevel grade) {
    if (_selectedGrade == grade) return;
    _selectedGrade = grade;
    notifyListeners();
    _save();
  }

  void selectStage(GradeLevel grade, int stage) {
    final maxAllowed = unlockedStageFor(grade);
    final clamped = stage.clamp(1, maxAllowed);
    _selectedGrade = grade;
    _selectedStages[grade] = clamped;
    notifyListeners();
    _save();
  }

  /// アイテムを購入し、所持数を+1して自動装備する
  bool buyItem(GameItemType item, {bool autoEquip = true}) {
    if (_coins < item.cost) return false;
    _coins -= item.cost;
    _itemInventory[item] = itemCount(item) + 1;
    if (autoEquip) {
      _equippedItems.add(item);
    }
    notifyListeners();
    _save();
    return true;
  }

  /// アイテムを所持していれば装備トグル、未所持なら購入して装備
  bool toggleOrBuyItem(GameItemType item) {
    if (itemCount(item) > 0) {
      if (_equippedItems.contains(item)) {
        _equippedItems.remove(item);
      } else {
        _equippedItems.add(item);
      }
      notifyListeners();
      _save();
      return true;
    }
    return buyItem(item, autoEquip: true);
  }

  /// バトル開始時に装備中アイテムを消費して、有効化されたセットを返す
  Set<GameItemType> consumeEquippedForRun() {
    final active = equippedItems;
    if (active.isEmpty) return {};

    for (final item in active) {
      final current = itemCount(item);
      if (current > 0) {
        _itemInventory[item] = current - 1;
      }
      if ((_itemInventory[item] ?? 0) <= 0) {
        _equippedItems.remove(item);
      }
    }
    notifyListeners();
    _save();
    return active;
  }

  /// ステージ終了結果を記録してコインや解放状況を更新
  StageResult recordStageEnd({
    required GradeLevel grade,
    required int stage,
    required bool cleared,
    required int score,
    required int correctCount,
    required int wrongCount,
    required int maxCombo,
    required double remainingSeconds,
  }) {
    final key = _stageKey(grade, stage);
    var stars = 0;
    var coinsEarned = 0;
    var unlockedNext = false;

    if (cleared) {
      if (wrongCount == 0 && remainingSeconds >= 10.0) {
        stars = 3;
      } else if (wrongCount <= 1 && remainingSeconds >= 5.0) {
        stars = 2;
      } else {
        stars = 1;
      }

      final baseCoins = 30 + (stage ~/ 2);
      final comboBonus = maxCombo * 2;
      final perfectBonus = wrongCount == 0 ? 25 : 0;
      final speedBonus = remainingSeconds.floor();
      coinsEarned = baseCoins + comboBonus + perfectBonus + speedBonus;

      final prevStars = _stageStars[key] ?? 0;
      if (stars > prevStars) {
        _stageStars[key] = stars;
      }

      final currentUnlocked = unlockedStageFor(grade);
      if (stage >= currentUnlocked && stage < GradeLevel.stagesPerGrade) {
        _unlockedStages[grade] = stage + 1;
        unlockedNext = true;
      }
    } else {
      // タイムアップでも少しコインを還元
      coinsEarned = (correctCount * 3).clamp(0, 25);
    }

    _coins += coinsEarned;

    final prevBest = _stageBestScores[key] ?? 0;
    final isNewBest = score > prevBest && score > 0;
    if (isNewBest) {
      _stageBestScores[key] = score;
    }

    notifyListeners();
    _save();

    return StageResult(
      grade: grade,
      stage: stage,
      cleared: cleared,
      score: score,
      correctCount: correctCount,
      wrongCount: wrongCount,
      maxCombo: maxCombo,
      remainingSeconds: remainingSeconds,
      stars: stars,
      coinsEarned: coinsEarned,
      isNewBest: isNewBest,
      unlockedNextStage: unlockedNext,
    );
  }

  /// エンドレス昇格モード終了時のハイスコア・到達レベル・コインを記録
  EndlessResult recordEndlessEnd({
    required int score,
    required int correctCount,
    required int maxCombo,
    required int reachedTierIndex,
  }) {
    final isNewRecord = score > _endlessBestScore && score > 0;
    if (isNewRecord) {
      _endlessBestScore = score;
    }
    if (correctCount > _endlessBestCount) {
      _endlessBestCount = correctCount;
    }
    if (reachedTierIndex > _endlessBestTierIndex) {
      _endlessBestTierIndex = reachedTierIndex;
    }

    final coinsEarned = (correctCount * 4 + maxCombo * 2).clamp(0, 300);
    _coins += coinsEarned;

    final reachedLabel = reachedTierIndex >= GradeLevel.values.length
        ? '∞ ENDLESS'
        : strings.gradeTitle(
            GradeLevel
                .values[reachedTierIndex.clamp(0, GradeLevel.values.length - 1)],
          );

    notifyListeners();
    _save();

    return EndlessResult(
      score: score,
      bestScore: _endlessBestScore,
      correctCount: correctCount,
      maxCombo: maxCombo,
      reachedTierIndex: reachedTierIndex,
      reachedLabel: reachedLabel,
      coinsEarned: coinsEarned,
      isNewRecord: isNewRecord,
    );
  }
}
