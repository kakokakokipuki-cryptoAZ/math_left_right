import 'package:material_ui/material_ui.dart';

/// ステージ開始前に装備できる補助アイテムの種類
enum GameItemType {
  timeExtend(
    id: 'time_extend',
    name: '時間延長 +5秒',
    shortLabel: '+5秒',
    description: '制限時間が30秒→35秒に延長',
    cost: 50,
    icon: Icons.timer_rounded,
    accentColor: Color(0xFF00F5D4),
  ),
  scoreBoost(
    id: 'score_boost',
    name: 'スコア +100%',
    shortLabel: 'スコア2倍',
    description: '獲得スコアがステージ中ずっと2倍',
    cost: 80,
    icon: Icons.bolt_rounded,
    accentColor: Color(0xFFFFD60A),
  ),
  shield(
    id: 'shield',
    name: 'ミス無効シールド',
    shortLabel: 'シールド',
    description: '1回だけ不正解時のコンボ途切れ＆-3秒を無効化',
    cost: 70,
    icon: Icons.shield_rounded,
    accentColor: Color(0xFF00BBF9),
  );

  const GameItemType({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.cost,
    required this.icon,
    required this.accentColor,
  });

  final String id;
  final String name;
  final String shortLabel;
  final String description;
  final int cost;
  final IconData icon;
  final Color accentColor;
}
