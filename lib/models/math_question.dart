/// 2択問題の出題モード
enum QuestionMode {
  /// 大小比較モード（大きい方を選べ！）
  compareLarger,

  /// 正誤判定モード（正しい式・公式を選べ！）
  chooseFormula,
}

/// 左右の選択肢
enum AnswerSide {
  left,
  right,
}

/// 自動生成される1問分のデータモデル
class MathQuestion {
  const MathQuestion({
    required this.mode,
    required this.prompt,
    required this.leftExpr,
    required this.rightExpr,
    required this.correctSide,
    required this.explanation,
    required this.topicTag,
  });

  final QuestionMode mode;

  /// 画面中央上部に表示する短い指示文
  final String prompt;

  /// 左カードの数式（ミニTeX記法対応）
  final String leftExpr;

  /// 右カードの数式（ミニTeX記法対応）
  final String rightExpr;

  /// 正解サイド
  final AnswerSide correctSide;

  /// 不正解時（またはシールド発動時）に下部へ表示する短い解説
  final String explanation;

  /// 分野タグ（例: "累乗の罠", "平方根", "3乗公式"）
  final String topicTag;

  bool isCorrect(AnswerSide selected) => selected == correctSide;
}
