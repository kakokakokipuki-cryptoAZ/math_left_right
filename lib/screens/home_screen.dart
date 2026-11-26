import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/game_item.dart';
import '../models/grade_level.dart';
import '../widgets/arcade_effects.dart';
import 'endless_game_screen.dart';
import 'game_screen.dart';

/// 学年・800ステージ選択＆アイテム装備を行うアーケードホーム画面
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.progress});

  final PlayerProgress progress;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _stagePage = 0; // 0: 1-20, 1: 21-40, ... 4: 81-100

  @override
  void initState() {
    super.initState();
    _syncPageWithSelectedStage();
  }

  void _syncPageWithSelectedStage() {
    final stage = widget.progress.selectedStageFor(widget.progress.selectedGrade);
    _stagePage = (stage - 1) ~/ 20;
  }

  Future<void> _startBattle(BuildContext context) async {
    final grade = widget.progress.selectedGrade;
    final stage = widget.progress.selectedStageFor(grade);
    final activeItems = widget.progress.consumeEquippedForRun();

    HapticFeedback.mediumImpact();
    if (!context.mounted) return;

    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => GameScreen(
          progress: widget.progress,
          grade: grade,
          stage: stage,
          activeItems: activeItems,
        ),
        transitionsBuilder: (_, anim, _, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
    if (mounted) {
      setState(() {
        _syncPageWithSelectedStage();
      });
    }
  }

  Future<void> _startEndless(BuildContext context) async {
    final activeItems = widget.progress.consumeEquippedForRun();
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;

    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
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
    return ListenableBuilder(
      listenable: widget.progress,
      builder: (context, _) {
        final grade = widget.progress.selectedGrade;
        final selectedStage = widget.progress.selectedStageFor(grade);
        final unlockedStage = widget.progress.unlockedStageFor(grade);
        final strings = widget.progress.strings;

        return Scaffold(
          body: NeonGridBackground(
            accentColor: grade.accentColor,
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(grade, strings),
                  const SizedBox(height: 10),
                  _buildEndlessBanner(context, strings),
                  const SizedBox(height: 10),
                  _buildGradeCarousel(grade, strings),
                  const SizedBox(height: 12),
                  _buildStageRangeTabs(grade),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _buildStageGrid(
                      grade: grade,
                      selectedStage: selectedStage,
                      unlockedStage: unlockedStage,
                    ),
                  ),
                  _buildBottomDock(context, grade, selectedStage, strings),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showLanguageSheet(BuildContext context, AppStrings strings) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF10152B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.chooseLanguageTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: AppLanguage.values.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, index) {
                      final lang = AppLanguage.values[index];
                      final selected = lang == widget.progress.language;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.progress.selectLanguage(lang);
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: selected
                                ? const Color(0xFF00F5D4).withValues(alpha: 0.16)
                                : const Color(0xFF161D38),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF00F5D4)
                                  : Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                lang.flag,
                                style: const TextStyle(fontSize: 22),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lang.nativeName,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      strings.mathStyleSummary(lang),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Color(0xFF00F5D4),
                                  size: 20,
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
        );
      },
    );
  }

  Widget _buildHeader(GradeLevel grade, AppStrings strings) {
    final lang = widget.progress.language;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      colors: [
                        grade.accentColor.withValues(alpha: 0.25),
                        grade.secondaryColor.withValues(alpha: 0.15),
                      ],
                    ),
                    border: Border.all(
                      color: grade.accentColor.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, color: grade.accentColor, size: 17),
                      const SizedBox(width: 4),
                      Text(
                        strings.appTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // 言語・国別数式切り替えボタン
          GestureDetector(
            onTap: () => _showLanguageSheet(context, strings),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(lang.flag, style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 4),
                  Text(
                    lang.shortCode,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          // クリア数バッジ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Text(
              '${widget.progress.totalClearedStages}/800',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white70,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 6),
          // コイン表示
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD60A).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFFFD60A).withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: Color(0xFFFFD60A),
                  size: 15,
                ),
                const SizedBox(width: 4),
                Text(
                  '${widget.progress.coins}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD60A),
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndlessBanner(BuildContext context, AppStrings strings) {
    final bestScore = widget.progress.endlessBestScore;
    final bestRank = widget.progress.endlessBestRankLabel;
    final bestCount = widget.progress.endlessBestCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => _startEndless(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF28123F),
                Color(0xFF141D3D),
              ],
            ),
            border: Border.all(
              color: const Color(0xFFFFD60A).withValues(alpha: 0.72),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF2E93).withValues(alpha: 0.2),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD60A), Color(0xFFFF2E93)],
                  ),
                ),
                child: const Icon(
                  Icons.all_inclusive_rounded,
                  color: Color(0xFF070913),
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.endlessTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.endlessSubtitle(bestRank, bestCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    strings.hiScoreLabel,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFFFD60A).withValues(alpha: 0.85),
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    '$bestScore',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD60A),
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Color(0xFFFFD60A),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGradeCarousel(GradeLevel selected, AppStrings strings) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: GradeLevel.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final g = GradeLevel.values[index];
          final isSelected = g == selected;
          final cleared = widget.progress.clearedCountFor(g);

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              widget.progress.selectGrade(g);
              setState(() {
                _syncPageWithSelectedStage();
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 152,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          g.accentColor.withValues(alpha: 0.28),
                          g.secondaryColor.withValues(alpha: 0.14),
                        ],
                      )
                    : null,
                color: isSelected ? null : const Color(0xFF101426),
                border: Border.all(
                  color: isSelected
                      ? g.accentColor
                      : Colors.white.withValues(alpha: 0.12),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: g.accentColor.withValues(alpha: 0.28),
                          blurRadius: 14,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          strings.gradeTitle(g),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: isSelected ? g.accentColor : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$cleared/100',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : Colors.white54,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    strings.gradeSubtitle(g),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      color: isSelected ? Colors.white70 : Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStageRangeTabs(GradeLevel grade) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, page) {
          final start = page * 20 + 1;
          final end = (page + 1) * 20;
          final isCurrent = _stagePage == page;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _stagePage = page);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: isCurrent
                    ? grade.accentColor.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                  color: isCurrent
                      ? grade.accentColor
                      : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Text(
                'STAGE $start–$end',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isCurrent ? grade.accentColor : Colors.white60,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStageGrid({
    required GradeLevel grade,
    required int selectedStage,
    required int unlockedStage,
  }) {
    final startStage = _stagePage * 20 + 1;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.08,
      ),
      itemCount: 20,
      itemBuilder: (context, index) {
        final stage = startStage + index;
        final isUnlocked = stage <= unlockedStage;
        final isSelected = stage == selectedStage;
        final stars = widget.progress.starsFor(grade, stage);

        return GestureDetector(
          onTap: isUnlocked
              ? () {
                  HapticFeedback.selectionClick();
                  widget.progress.selectStage(grade, stage);
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: !isUnlocked
                  ? const Color(0xFF0C0F1D).withValues(alpha: 0.65)
                  : isSelected
                      ? grade.accentColor.withValues(alpha: 0.22)
                      : const Color(0xFF11162B),
              border: Border.all(
                color: !isUnlocked
                    ? Colors.white.withValues(alpha: 0.06)
                    : isSelected
                        ? grade.accentColor
                        : stars > 0
                            ? grade.accentColor.withValues(alpha: 0.45)
                            : Colors.white.withValues(alpha: 0.14),
                width: isSelected ? 2.2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: grade.accentColor.withValues(alpha: 0.35),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!isUnlocked)
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.22),
                  )
                else
                  Text(
                    '$stage',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isSelected ? grade.accentColor : Colors.white,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (sIdx) {
                    final filled = sIdx < stars;
                    return Icon(
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
                      size: 13,
                      color: filled
                          ? const Color(0xFFFFD60A)
                          : Colors.white.withValues(alpha: isUnlocked ? 0.22 : 0.08),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomDock(
    BuildContext context,
    GradeLevel grade,
    int selectedStage,
    AppStrings strings,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1022).withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // アイテム装備・ショップバー
          Row(
            children: GameItemType.values.map((item) {
              final count = widget.progress.itemCount(item);
              final equipped = widget.progress.isEquipped(item);
              final canAfford = widget.progress.coins >= item.cost;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () {
                      final ok = widget.progress.toggleOrBuyItem(item);
                      if (ok) {
                        HapticFeedback.lightImpact();
                      } else {
                        HapticFeedback.vibrate();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.notEnoughCoins(item.cost)),
                            duration: const Duration(seconds: 1),
                            backgroundColor: const Color(0xFFFF1744),
                          ),
                        );
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: equipped
                            ? item.accentColor.withValues(alpha: 0.22)
                            : const Color(0xFF151B33),
                        border: Border.all(
                          color: equipped
                              ? item.accentColor
                              : count > 0
                                  ? item.accentColor.withValues(alpha: 0.45)
                                  : Colors.white.withValues(alpha: 0.14),
                          width: equipped ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                item.icon,
                                size: 15,
                                color: equipped || count > 0 || canAfford
                                    ? item.accentColor
                                    : Colors.white38,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  strings.itemShort(item),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            equipped
                                ? strings.itemEquipped(count)
                                : count > 0
                                    ? strings.itemOwned(count)
                                    : strings.itemCost(item.cost),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: equipped
                                  ? item.accentColor
                                  : count > 0
                                      ? Colors.white70
                                      : canAfford
                                          ? const Color(0xFFFFD60A)
                                          : Colors.white38,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // バトル開始ボタン
          SizedBox(
            width: double.infinity,
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [grade.accentColor, grade.secondaryColor],
                ),
                boxShadow: [
                  BoxShadow(
                    color: grade.accentColor.withValues(alpha: 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () => _startBattle(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF070913),
                        size: 28,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        strings.battleStartButton(grade, selectedStage),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF070913),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
