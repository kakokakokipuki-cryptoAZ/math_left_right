import 'dart:math';

import '../l10n/app_strings.dart';
import '../models/grade_level.dart';
import '../models/math_question.dart';

/// 学年（小5〜高3）とステージ番号（1〜100）および言語・地域別数式表記に応じて、
/// 左右2択の比較・正誤判定問題を無限に自動生成するエンジン。
/// 比の表現を含め、カード内の数式には特定言語の文章を使わず純粋な数式で出題する。
class QuestionGenerator {
  QuestionGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  /// 指定された学年・ステージ・言語表記に応じた1問を生成する
  MathQuestion generate(
    GradeLevel grade,
    int stage, {
    AppLanguage language = AppLanguage.ja,
  }) {
    final clampedStage = stage.clamp(1, GradeLevel.stagesPerGrade);
    final tier = clampedStage <= 33
        ? 1
        : clampedStage <= 66
            ? 2
            : 3;

    switch (grade) {
      case GradeLevel.elem5:
        return _genElem5(tier, language);
      case GradeLevel.elem6:
        return _genElem6(tier, language);
      case GradeLevel.junior1:
        return _genJunior1(tier, language);
      case GradeLevel.junior2:
        return _genJunior2(tier, language);
      case GradeLevel.junior3:
        return _genJunior3(tier, language);
      case GradeLevel.high1:
        return _genHigh1(tier, language);
      case GradeLevel.high2:
        return _genHigh2(tier, language);
      case GradeLevel.high3:
        return _genHigh3(tier, language);
    }
  }

  // ===========================================================================
  // 小学5年：分数・小数・割合のハイスピード比較
  // ===========================================================================
  MathQuestion _genElem5(int tier, AppLanguage lang) {
    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        return _retryUntilDistinct(lang, () {
          final maxDen = tier == 1 ? 9 : (tier == 2 ? 13 : 17);
          final d1 = _randRange(3, maxDen);
          final d2 = _randRange(3, maxDen);
          final n1 = _randRange(1, d1 - 1);
          final n2 = _randRange(1, d2 - 1);
          final v1 = n1 / d1;
          final v2 = n2 / d2;
          if ((v1 - v2).abs() < 0.004) return null;
          if (tier >= 2 && (v1 - v2).abs() > 0.25) return null;
          final cd = (d1 * d2) ~/ _gcd(d1, d2);
          final cn1 = n1 * (cd ~/ d1);
          final cn2 = n2 * (cd ~/ d2);
          return _buildCompare(
            lang: lang,
            exprA: '\\frac{$n1}{$d1}',
            valA: v1,
            dispA: '$cn1/$cd',
            exprB: '\\frac{$n2}{$d2}',
            valB: v2,
            dispB: '$cn2/$cd',
            topicKey: 'fractions',
          );
        });

      case 1:
        return _retryUntilDistinct(lang, () {
          const niceDecimals = [0.25, 0.5, 0.75, 1.2, 1.5, 0.4, 0.8, 1.25, 2.5];
          final a1 = niceDecimals[_rng.nextInt(niceDecimals.length)];
          final a2 = niceDecimals[_rng.nextInt(niceDecimals.length)];
          final b1 = _randRange(2, tier == 1 ? 12 : 20);
          final b2 = _randRange(2, tier == 1 ? 12 : 20);
          final v1 = _round6(a1 * b1);
          final v2 = _round6(a2 * b2);
          if ((v1 - v2).abs() < 0.05) return null;
          if (tier >= 2 && (v1 - v2).abs() > 4.0) return null;
          return _buildCompare(
            lang: lang,
            exprA: '${_fmtDec(a1, lang)} \\times $b1',
            valA: v1,
            dispA: _fmtDec(v1, lang),
            exprB: '${_fmtDec(a2, lang)} \\times $b2',
            valB: v2,
            dispB: _fmtDec(v2, lang),
            topicKey: 'decimals',
          );
        });

      case 2:
        return _retryUntilDistinct(lang, () {
          const dens = [4, 5, 8, 10, 20];
          final d = dens[_rng.nextInt(tier == 1 ? 3 : dens.length)];
          final n = _randRange(1, d - 1);
          final v1 = n / d;
          final delta = (_rng.nextBool() ? 1 : -1) *
              (tier == 1 ? 0.08 : (tier == 2 ? 0.04 : 0.02));
          final dec = ((v1 + delta) * 100).round() / 100.0;
          if (dec <= 0 || dec >= 1.2 || (v1 - dec).abs() < 0.01) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\frac{$n}{$d}',
            valA: v1,
            dispA: _fmtDec(_round6(v1), lang),
            exprB: _fmtDec(dec, lang),
            valB: dec,
            dispB: _fmtDec(dec, lang),
            topicKey: 'frac_dec',
          );
        });

      default:
        // 割合比較（言語非依存の純粋数式表記）
        return _retryUntilDistinct(lang, () {
          final base1 = _randRange(4, 25) * 10;
          final base2 = _randRange(4, 25) * 10;
          final p1 = _randRange(1, 9) * (tier == 1 ? 10 : 5);
          final p2 = _randRange(1, 9) * (tier == 1 ? 10 : 5);
          final v1 = base1 * p1 / 100.0;
          final v2 = base2 * p2 / 100.0;
          if ((v1 - v2).abs() < 0.5) return null;
          return _buildCompare(
            lang: lang,
            exprA: '$base1 \\times $p1\\%',
            valA: v1,
            dispA: _fmtDec(v1, lang),
            exprB: '$base2 \\times $p2\\%',
            valB: v2,
            dispB: _fmtDec(v2, lang),
            topicKey: 'percent',
          );
        });
    }
  }

  // ===========================================================================
  // 小学6年：分数の乗除・比の分数表現・小数混在
  // ===========================================================================
  MathQuestion _genElem6(int tier, AppLanguage lang) {
    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        return _retryUntilDistinct(lang, () {
          final n1 = _randRange(1, 7);
          final d1 = _randRange(2, 8);
          final n2 = _randRange(1, 7);
          final d2 = _randRange(2, 8);
          final n3 = _randRange(1, 7);
          final d3 = _randRange(2, 8);
          final n4 = _randRange(1, 7);
          final d4 = _randRange(2, 8);
          final v1 = (n1 / d1) * (n2 / d2);
          final v2 = (n3 / d3) / (n4 / d4);
          if ((v1 - v2).abs() < 0.04 || v2 > 4.0) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\frac{$n1}{$d1} \\times \\frac{$n2}{$d2}',
            valA: v1,
            dispA: _fmtFractionOrDec(n1 * n2, d1 * d2),
            exprB: '\\frac{$n3}{$d3} ${lang.divCommand} \\frac{$n4}{$d4}',
            valB: v2,
            dispB: _fmtFractionOrDec(n3 * d4, d3 * n4),
            topicKey: 'frac_ops',
          );
        });

      case 1:
        return _retryUntilDistinct(lang, () {
          const decs = [0.25, 0.5, 0.75, 0.4, 0.6, 0.8, 1.25];
          final dec = decs[_rng.nextInt(decs.length)];
          final mul1 = _randRange(4, 18);
          final den = _randRange(3, 9);
          final num = _randRange(1, den + 2);
          final mul2 = den * _randRange(1, tier == 1 ? 3 : 5);
          final v1 = dec * mul1;
          final v2 = (num * mul2) / den;
          if ((v1 - v2).abs() < 0.2) return null;
          return _buildCompare(
            lang: lang,
            exprA: '${_fmtDec(dec, lang)} \\times $mul1',
            valA: v1,
            dispA: _fmtDec(v1, lang),
            exprB: '\\frac{$num}{$den} \\times $mul2',
            valB: v2,
            dispB: _fmtDec(v2, lang),
            topicKey: 'frac_dec',
          );
        });

      case 2:
        // 比をすべて分数化：約分や通分を含む分数バトル
        return _retryUntilDistinct(lang, () {
          final k1 = _randRange(2, 4);
          final k2 = _randRange(2, 4);
          final a1 = _randRange(2, tier == 1 ? 7 : 12);
          final b1 = _randRange(a1 + 1, tier == 1 ? 9 : 15);
          final a2 = _randRange(2, tier == 1 ? 7 : 12);
          final b2 = _randRange(a2 + 1, tier == 1 ? 9 : 15);
          final v1 = a1 / b1;
          final v2 = a2 / b2;
          if ((v1 - v2).abs() < 0.02 || (v1 - v2).abs() > 0.45) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\frac{${a1 * k1}}{${b1 * k1}}',
            valA: v1,
            dispA: _fmtFractionOrDec(a1, b1),
            exprB: '\\frac{${a2 * k2}}{${b2 * k2}}',
            valB: v2,
            dispB: _fmtFractionOrDec(a2, b2),
            topicKey: 'fractions',
          );
        });

      default:
        return _retryUntilDistinct(lang, () {
          final r = _randRange(2, tier == 1 ? 6 : 12);
          final v1 = 3.14 * r;
          final offset = (_rng.nextBool() ? 1 : -1) * _randRange(1, 3);
          final target = v1.round() + offset;
          if (target <= 0 || (v1 - target).abs() < 0.2) return null;
          return _buildCompare(
            lang: lang,
            exprA: '${_fmtDec(3.14, lang)} \\times $r',
            valA: v1,
            dispA: _fmtDec(_round6(v1), lang),
            exprB: '$target',
            valB: target.toDouble(),
            dispB: '$target',
            topicKey: 'pi_est',
          );
        });
    }
  }

  // ===========================================================================
  // 中学1年：正負の数・累乗の引っ掛け (-3² vs (-3)²)・分配法則
  // ===========================================================================
  MathQuestion _genJunior1(int tier, AppLanguage lang) {
    final pick = _rng.nextInt(5);
    switch (pick) {
      case 0:
      case 1:
        return _retryUntilDistinct(lang, () {
          final a = _randRange(2, tier == 1 ? 6 : 10);
          final b = _randRange(2, tier == 1 ? 6 : 9);
          final expA = _rng.nextBool() ? 2 : 3;
          final expB = _rng.nextBool() ? 2 : 3;
          final aParen = _rng.nextBool();
          final bParen = !aParen || _rng.nextBool();

          final valA =
              aParen ? pow(-a, expA).toDouble() : -pow(a, expA).toDouble();
          final valB =
              bParen ? pow(-b, expB).toDouble() : -pow(b, expB).toDouble();
          if ((valA - valB).abs() < 0.5) return null;

          final exprA = aParen ? '(-$a)^{$expA}' : '-$a^{$expA}';
          final exprB = bParen ? '(-$b)^{$expB}' : '-$b^{$expB}';
          return _buildCompare(
            lang: lang,
            exprA: exprA,
            valA: valA,
            dispA: _fmtSignedInt(valA.toInt()),
            exprB: exprB,
            valB: valB,
            dispB: _fmtSignedInt(valB.toInt()),
            topicKey: 'power_trap',
          );
        });

      case 2:
        return _retryUntilDistinct(lang, () {
          final maxD = tier == 1 ? 7 : 13;
          final d1 = _randRange(3, maxD);
          final d2 = _randRange(3, maxD);
          final n1 = _randRange(1, d1 - 1);
          final n2 = _randRange(1, d2 - 1);
          final v1 = -n1 / d1;
          final v2 = -n2 / d2;
          if ((v1 - v2).abs() < 0.015) return null;
          return _buildCompare(
            lang: lang,
            exprA: '-\\frac{$n1}{$d1}',
            valA: v1,
            dispA: '-${_fmtDec(_round6(-v1), lang)}',
            exprB: '-\\frac{$n2}{$d2}',
            valB: v2,
            dispB: '-${_fmtDec(_round6(-v2), lang)}',
            topicKey: 'neg_frac',
          );
        });

      case 3:
        return _retryUntilDistinct(lang, () {
          final a = _randRange(2, 9);
          final b = _randRange(2, 9);
          final c = _randRange(1, 8);
          final v1 = (-a) * b + c;
          final v2 = a * (-b + c);
          if (v1 == v2) return null;
          return _buildCompare(
            lang: lang,
            exprA: '-$a \\times $b + $c',
            valA: v1.toDouble(),
            dispA: _fmtSignedInt(v1),
            exprB: '$a \\times (-$b + $c)',
            valB: v2.toDouble(),
            dispB: _fmtSignedInt(v2),
            topicKey: 'signed_ops',
          );
        });

      default:
        final a = _randRange(2, 6);
        final b = _randRange(1, 7);
        final c = _randRange(2, 5);
        if (_rng.nextBool()) {
          final correct = '-($a x - $b) = -${a}x + $b';
          final wrong = '-($a x - $b) = -${a}x - $b';
          return _buildFormula(
            lang: lang,
            correctExpr: correct,
            wrongExpr: wrong,
            explanationKey: 'neg_paren',
            formulaPreview: '-${a}x + $b',
            topicKey: 'distributive',
          );
        } else {
          final altCorrect = '$c(x - $b) = ${c}x - ${c * b}';
          final altWrong = '$c(x - $b) = ${c}x - $b';
          return _buildFormula(
            lang: lang,
            correctExpr: altCorrect,
            wrongExpr: altWrong,
            explanationKey: 'distrib',
            formulaPreview: '${c}x - ${c * b}',
            topicKey: 'distributive',
          );
        }
    }
  }

  // ===========================================================================
  // 中学2年：指数法則・一次関数・分数四則比較
  // ===========================================================================
  MathQuestion _genJunior2(int tier, AppLanguage lang) {
    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        return _retryUntilDistinct(lang, () {
          final c = _randRange(2, 4);
          final p1 = _randRange(2, 4);
          final p2 = _randRange(2, 3);
          final coefPow = pow(c, p2).toInt();
          final expMul = p1 * p2;
          final wrongType = _rng.nextInt(2);
          final correctExpr = '(${c}a^{$p1})^{$p2} = ${coefPow}a^{$expMul}';
          final wrongExpr = wrongType == 0
              ? '(${c}a^{$p1})^{$p2} = ${c * p2}a^{$expMul}'
              : '(${c}a^{$p1})^{$p2} = ${coefPow}a^{${p1 + p2}}';
          if (wrongExpr == correctExpr) return null;
          return _buildFormula(
            lang: lang,
            correctExpr: correctExpr,
            wrongExpr: wrongExpr,
            explanationKey: 'exp_mul',
            formulaPreview: '${coefPow}a^$expMul',
            topicKey: 'exp_law',
          );
        });

      case 1:
        return _retryUntilDistinct(lang, () {
          final a1 = (_rng.nextBool() ? 1 : -1) * _randRange(2, 5);
          final x1 = _randRange(-4, 5);
          final b1 = _randRange(-6, 8);
          final a2 = (_rng.nextBool() ? 1 : -1) * _randRange(2, 5);
          final x2 = _randRange(-4, 5);
          final b2 = _randRange(-6, 8);
          final y1 = a1 * x1 + b1;
          final y2 = a2 * x2 + b2;
          if (y1 == y2) return null;
          final s1 = b1 >= 0 ? '+ $b1' : '- ${-b1}';
          final s2 = b2 >= 0 ? '+ $b2' : '- ${-b2}';
          return _buildCompare(
            lang: lang,
            exprA: '$a1 \\times ($x1) $s1',
            valA: y1.toDouble(),
            dispA: '$y1',
            exprB: '$a2 \\times ($x2) $s2',
            valB: y2.toDouble(),
            dispB: '$y2',
            topicKey: 'linear_fn',
          );
        });

      case 2:
        // 日本語文章を排し、分数・指数・絶対値の純粋な数式比較へ
        return _retryUntilDistinct(lang, () {
          final d1 = _randRange(3, 8);
          final n1 = _randRange(1, d1 - 1);
          final d2 = _randRange(3, 8);
          final n2 = _randRange(1, d2 - 1);
          final v1 = (n1 / d1) + (1 / 2);
          final v2 = (n2 / d2) + (1 / 3);
          if ((v1 - v2).abs() < 0.03) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\frac{$n1}{$d1} + \\frac{1}{2}',
            valA: v1,
            dispA: _fmtFractionOrDec(n1 * 2 + d1, d1 * 2),
            exprB: '\\frac{$n2}{$d2} + \\frac{1}{3}',
            valB: v2,
            dispB: _fmtFractionOrDec(n2 * 3 + d2, d2 * 3),
            topicKey: 'fractions',
          );
        });

      default:
        final a = _randRange(2, 5);
        final b = _randRange(2, 5);
        final c = _randRange(2, 5);
        final d = _randRange(1, 5);
        final rx = a - c;
        final ry = -a * b + c * d;
        final rySign = ry >= 0 ? '+ ${ry}y' : '- ${-ry}y';
        final wrongRy = -a * b - c * d;
        final wrongSign = wrongRy >= 0 ? '+ ${wrongRy}y' : '- ${-wrongRy}y';
        if (ry == wrongRy) {
          return _buildFormula(
            lang: lang,
            correctExpr: '3(x - 2y) - 2(x - y) = x - 4y',
            wrongExpr: '3(x - 2y) - 2(x - y) = x - 8y',
            explanationKey: 'poly_sub',
            formulaPreview: 'x - 4y',
            topicKey: 'algebra_eval',
          );
        }
        return _buildFormula(
          lang: lang,
          correctExpr: '$a(x - ${b}y) - $c(x - ${d}y) = ${rx}x $rySign',
          wrongExpr: '$a(x - ${b}y) - $c(x - ${d}y) = ${rx}x $wrongSign',
          explanationKey: 'poly_sub',
          formulaPreview: '${rx}x $rySign',
          topicKey: 'algebra_eval',
        );
    }
  }

  // ===========================================================================
  // 中学3年：平方根の大小 ＋ 展開・因数分解
  // ===========================================================================
  MathQuestion _genJunior3(int tier, AppLanguage lang) {
    if (_rng.nextDouble() < 0.45) {
      return _genJunior3Formula(tier, lang);
    }

    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        return _retryUntilDistinct(lang, () {
          final k = _randRange(3, tier == 1 ? 9 : 15);
          final sq = k * k;
          final delta =
              (_rng.nextBool() ? 1 : -1) * _randRange(1, tier == 1 ? 4 : 2);
          final n = sq + delta;
          if (n <= 1 || _isPerfectSquare(n)) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\sqrt{$n}',
            valA: sqrt(n),
            dispA: '√$n',
            exprB: '$k',
            valB: k.toDouble(),
            dispB: '√$sq (= $k)',
            topicKey: 'sqrt',
          );
        });

      case 1:
        return _retryUntilDistinct(lang, () {
          final a = _randRange(2, 5);
          final b = _nonSquare(_randRange(2, 11));
          final c = _randRange(2, 5);
          final d = _nonSquare(_randRange(2, 11));
          final insideA = a * a * b;
          final insideB = c * c * d;
          if (insideA == insideB) return null;
          if (tier >= 2 && (insideA - insideB).abs() > 15) return null;
          return _buildCompare(
            lang: lang,
            exprA: '$a\\sqrt{$b}',
            valA: sqrt(insideA.toDouble()),
            dispA: '√$insideA',
            exprB: '$c\\sqrt{$d}',
            valB: sqrt(insideB.toDouble()),
            dispB: '√$insideB',
            topicKey: 'sqrt',
          );
        });

      case 2:
        return _retryUntilDistinct(lang, () {
          final k = _randRange(3, 10);
          final sq = k * k;
          final n = sq + (_rng.nextBool() ? 1 : -1) * _randRange(1, 3);
          if (n <= 1 || _isPerfectSquare(n)) return null;
          return _buildCompare(
            lang: lang,
            exprA: '-\\sqrt{$n}',
            valA: -sqrt(n),
            dispA: '-√$n',
            exprB: '-$k',
            valB: -k.toDouble(),
            dispB: '-√$sq (= -$k)',
            topicKey: 'sqrt',
          );
        });

      default:
        return _retryUntilDistinct(lang, () {
          final a = _nonSquare(_randRange(2, 6));
          final b = _nonSquare(_randRange(2, 6));
          if (a == b) return null;
          final sum = sqrt(a) + sqrt(b);
          final approxSq = (sum * sum).round();
          final c = approxSq + (_rng.nextBool() ? 1 : -1);
          if (c <= 2 || _isPerfectSquare(c)) return null;
          final valB = sqrt(c);
          if ((sum - valB).abs() < 0.05) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\sqrt{$a} + \\sqrt{$b}',
            valA: sum,
            dispA: _fmtDec(_round6(sum), lang),
            exprB: '\\sqrt{$c}',
            valB: valB,
            dispB: _fmtDec(_round6(valB), lang),
            topicKey: 'sqrt',
          );
        });
    }
  }

  MathQuestion _genJunior3Formula(int tier, AppLanguage lang) {
    final a = _randRange(2, tier == 1 ? 5 : 9);
    final b = _randRange(2, tier == 1 ? 5 : 8);
    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        final wrong = _rng.nextBool()
            ? '(x + $a)^{2} = x^{2} + ${a * a}'
            : '(x + $a)^{2} = x^{2} + ${a}x + ${a * a}';
        return _buildFormula(
          lang: lang,
          correctExpr: '(x + $a)^{2} = x^{2} + ${2 * a}x + ${a * a}',
          wrongExpr: wrong,
          explanationKey: 'sq_sum',
          formulaPreview: 'x² + ${2 * a}x + ${a * a}',
          topicKey: 'expansion',
        );
      case 1:
        return _buildFormula(
          lang: lang,
          correctExpr: '(x - $a)^{2} = x^{2} - ${2 * a}x + ${a * a}',
          wrongExpr: '(x - $a)^{2} = x^{2} - ${2 * a}x - ${a * a}',
          explanationKey: 'sq_diff',
          formulaPreview: 'x² - ${2 * a}x + ${a * a}',
          topicKey: 'expansion',
        );
      case 2:
        return _buildFormula(
          lang: lang,
          correctExpr: 'x^{2} - ${a * a} = (x + $a)(x - $a)',
          wrongExpr: 'x^{2} - ${a * a} = (x - $a)^{2}',
          explanationKey: 'diff_sq',
          formulaPreview: '(x+$a)(x-$a)',
          topicKey: 'factoring',
        );
      default:
        final twoAb = 2 * a * b;
        return _buildFormula(
          lang: lang,
          correctExpr: '(${a}x - $b)^{2} = ${a * a}x^{2} - ${twoAb}x + ${b * b}',
          wrongExpr: '(${a}x - $b)^{2} = ${a * a}x^{2} - ${a * b}x + ${b * b}',
          explanationKey: 'sq_sum',
          formulaPreview: '${a * a}x² - ${twoAb}x + ${b * b}',
          topicKey: 'expansion',
        );
    }
  }

  // ===========================================================================
  // 高校1年：3乗の公式・累乗・三角比 (sen/tg対応)
  // ===========================================================================
  MathQuestion _genHigh1(int tier, AppLanguage lang) {
    if (_rng.nextDouble() < 0.48) {
      return _genHigh1Formula(lang);
    }

    final pick = _rng.nextInt(3);
    switch (pick) {
      case 0:
        final pairs = [
          ('2^{10}', 1024.0, '1024', '10^{3}', 1000.0, '1000'),
          ('3^{4}', 81.0, '81', '4^{3}', 64.0, '64'),
          ('5^{3}', 125.0, '125', '11^{2}', 121.0, '121'),
          ('2^{7}', 128.0, '128', '5^{3}', 125.0, '125'),
          ('3^{5}', 243.0, '243', '2^{8}', 256.0, '256'),
          ('6^{3}', 216.0, '216', '15^{2}', 225.0, '225'),
          ('7^{3}', 343.0, '343', '18^{2}', 324.0, '324'),
        ];
        final p = pairs[_rng.nextInt(pairs.length)];
        return _buildCompare(
          lang: lang,
          exprA: p.$1,
          valA: p.$2,
          dispA: p.$3,
          exprB: p.$4,
          valB: p.$5,
          dispB: p.$6,
          topicKey: 'powers',
        );

      case 1:
        final sinC = lang.sinCmd;
        final tanC = lang.tanCmd;
        final trigs = [
          ('$sinC 30^{\\circ}', 0.5, _fmtDec(0.5, lang)),
          ('$sinC 45^{\\circ}', sqrt(2) / 2, '√2/2'),
          ('$sinC 60^{\\circ}', sqrt(3) / 2, '√3/2'),
          ('\\cos 30^{\\circ}', sqrt(3) / 2, '√3/2'),
          ('\\cos 45^{\\circ}', sqrt(2) / 2, '√2/2'),
          ('\\cos 60^{\\circ}', 0.5, _fmtDec(0.5, lang)),
          ('$tanC 30^{\\circ}', 1 / sqrt(3), '1/√3'),
          ('$tanC 45^{\\circ}', 1.0, '1'),
          ('$tanC 60^{\\circ}', sqrt(3), '√3'),
          ('$sinC 120^{\\circ}', sqrt(3) / 2, '√3/2'),
          ('\\cos 120^{\\circ}', -0.5, _fmtDec(-0.5, lang)),
          ('$tanC 135^{\\circ}', -1.0, '-1'),
        ];
        return _retryUntilDistinct(lang, () {
          final t1 = trigs[_rng.nextInt(trigs.length)];
          final t2 = trigs[_rng.nextInt(trigs.length)];
          if ((t1.$2 - t2.$2).abs() < 0.04) return null;
          return _buildCompare(
            lang: lang,
            exprA: t1.$1,
            valA: t1.$2,
            dispA: t1.$3,
            exprB: t2.$1,
            valB: t2.$2,
            dispB: t2.$3,
            topicKey: 'trig',
          );
        });

      default:
        return _retryUntilDistinct(lang, () {
          final n = _randRange(5, 19);
          if (_isPerfectSquare(n)) return null;
          final k = sqrt(n).floor();
          final exprA = '|${k - 1} - \\sqrt{$n}|';
          final valA = (sqrt(n) - (k - 1)).abs();
          final exprB = '\\sqrt{$n} - ${k + 1}';
          final valB = sqrt(n) - (k + 1);
          if ((valA - valB).abs() < 0.2) return null;
          return _buildCompare(
            lang: lang,
            exprA: exprA,
            valA: valA,
            dispA: _fmtDec(_round6(valA), lang),
            exprB: exprB,
            valB: valB,
            dispB: _fmtDec(_round6(valB), lang),
            topicKey: 'abs_sqrt',
          );
        });
    }
  }

  MathQuestion _genHigh1Formula(AppLanguage lang) {
    final sinC = lang.sinCmd;
    final tanC = lang.tanCmd;
    final formulas = [
      (
        '(a + b)^{3} = a^{3} + 3a^{2}b + 3ab^{2} + b^{3}',
        '(a + b)^{3} = a^{3} + b^{3}',
        'cube_sum',
        'a³ + 3a²b + 3ab² + b³',
      ),
      (
        '(a + b)^{3} = a^{3} + 3a^{2}b + 3ab^{2} + b^{3}',
        '(a + b)^{3} = a^{3} + 3a^{2}b + 3ab^{2} - b^{3}',
        'cube_sum',
        '+ b³',
      ),
      (
        '(a - b)^{3} = a^{3} - 3a^{2}b + 3ab^{2} - b^{3}',
        '(a - b)^{3} = a^{3} - 3a^{2}b - 3ab^{2} - b^{3}',
        'cube_diff',
        'a³ - 3a²b + 3ab² - b³',
      ),
      (
        'a^{3} + b^{3} = (a + b)(a^{2} - ab + b^{2})',
        'a^{3} + b^{3} = (a + b)(a^{2} + ab + b^{2})',
        'sum_cubes',
        '(a+b)(a²-ab+b²)',
      ),
      (
        'a^{3} - b^{3} = (a - b)(a^{2} + ab + b^{2})',
        'a^{3} - b^{3} = (a - b)(a^{2} - ab + b^{2})',
        'diff_cubes',
        '(a-b)(a²+ab+b²)',
      ),
      (
        '$sinC^{2}\\theta + \\cos^{2}\\theta = 1',
        '$sinC^{2}\\theta - \\cos^{2}\\theta = 1',
        'trig_id',
        'sin²θ + cos²θ = 1',
      ),
      (
        '1 + $tanC^{2}\\theta = \\frac{1}{\\cos^{2}\\theta}',
        '1 + $tanC^{2}\\theta = \\frac{1}{$sinC^{2}\\theta}',
        'trig_id',
        '1 / cos²θ',
      ),
    ];
    final f = formulas[_rng.nextInt(formulas.length)];
    return _buildFormula(
      lang: lang,
      correctExpr: f.$1,
      wrongExpr: f.$2,
      explanationKey: f.$3,
      formulaPreview: f.$4,
      topicKey: 'cubic_formula',
    );
  }

  // ===========================================================================
  // 高校2年：対数・有理数指数・弧度法・定積分
  // ===========================================================================
  MathQuestion _genHigh2(int tier, AppLanguage lang) {
    if (_rng.nextDouble() < 0.45) {
      return _genHigh2Formula(lang);
    }

    final pick = _rng.nextInt(4);
    switch (pick) {
      case 0:
        final logs = [
          ('\\log_{2} 8', 3.0, '3'),
          ('\\log_{3} 81', 4.0, '4'),
          ('\\log_{2} 10', log(10) / log(2), _fmtDec(3.32, lang)),
          ('\\log_{3} 25', log(25) / log(3), _fmtDec(2.93, lang)),
          ('\\log_{5} 125', 3.0, '3'),
          ('\\log_{2} 32', 5.0, '5'),
          ('\\log_{4} 64', 3.0, '3'),
          ('\\log_{2} \\frac{1}{4}', -2.0, '-2'),
          ('\\log_{1/2} 8', -3.0, '-3'),
          ('\\log_{3} 10', log(10) / log(3), _fmtDec(2.10, lang)),
          (_fmtDec(2.5, lang), 2.5, _fmtDec(2.5, lang)),
          ('3', 3.0, '3'),
        ];
        return _retryUntilDistinct(lang, () {
          final a = logs[_rng.nextInt(logs.length)];
          final b = logs[_rng.nextInt(logs.length)];
          if ((a.$2 - b.$2).abs() < 0.05) return null;
          return _buildCompare(
            lang: lang,
            exprA: a.$1,
            valA: a.$2,
            dispA: a.$3,
            exprB: b.$1,
            valB: b.$2,
            dispB: b.$3,
            topicKey: 'logs',
          );
        });

      case 1:
        final exps = [
          ('2^{\\frac{1}{2}}', pow(2, 0.5).toDouble(), '√2'),
          ('3^{\\frac{1}{3}}', pow(3, 1 / 3).toDouble(), '∛3'),
          ('5^{\\frac{1}{4}}', pow(5, 0.25).toDouble(), '⁴√5'),
          ('(\\frac{1}{2})^{-3}', 8.0, '8'),
          ('(\\frac{1}{3})^{-2}', 9.0, '9'),
          ('8^{\\frac{2}{3}}', 4.0, '4'),
          ('27^{\\frac{2}{3}}', 9.0, '9'),
          ('16^{\\frac{3}{4}}', 8.0, '8'),
        ];
        return _retryUntilDistinct(lang, () {
          final a = exps[_rng.nextInt(exps.length)];
          final b = exps[_rng.nextInt(exps.length)];
          if ((a.$2 - b.$2).abs() < 0.02) return null;
          return _buildCompare(
            lang: lang,
            exprA: a.$1,
            valA: a.$2,
            dispA: a.$3,
            exprB: b.$1,
            valB: b.$2,
            dispB: b.$3,
            topicKey: 'powers',
          );
        });

      case 2:
        return _retryUntilDistinct(lang, () {
          final a = _randRange(1, 4);
          final b = _randRange(1, 3);
          final c = _randRange(2, 6);
          final d = _randRange(1, 3);
          final coefA = a * 3;
          final valA = a * pow(b, 3).toDouble();
          final coefB = c * 2;
          final valB = c * pow(d, 2).toDouble();
          if ((valA - valB).abs() < 0.5) return null;
          return _buildCompare(
            lang: lang,
            exprA: '\\int_{0}^{$b} ${coefA}x^{2}\\,dx',
            valA: valA,
            dispA: '${valA.toInt()}',
            exprB: '\\int_{0}^{$d} ${coefB}x\\,dx',
            valB: valB,
            dispB: '${valB.toInt()}',
            topicKey: 'def_int',
          );
        });

      default:
        final sinC = lang.sinCmd;
        final tanC = lang.tanCmd;
        final rads = [
          ('$sinC \\frac{\\pi}{6}', 0.5, _fmtDec(0.5, lang)),
          ('$sinC \\frac{\\pi}{4}', sqrt(2) / 2, '√2/2'),
          ('$sinC \\frac{\\pi}{3}', sqrt(3) / 2, '√3/2'),
          ('\\cos \\frac{\\pi}{3}', 0.5, _fmtDec(0.5, lang)),
          ('\\cos \\frac{2\\pi}{3}', -0.5, _fmtDec(-0.5, lang)),
          ('$tanC \\frac{\\pi}{3}', sqrt(3), '√3'),
          ('$tanC \\frac{\\pi}{4}', 1.0, '1'),
          ('$sinC \\frac{3\\pi}{2}', -1.0, '-1'),
        ];
        return _retryUntilDistinct(lang, () {
          final a = rads[_rng.nextInt(rads.length)];
          final b = rads[_rng.nextInt(rads.length)];
          if ((a.$2 - b.$2).abs() < 0.05) return null;
          return _buildCompare(
            lang: lang,
            exprA: a.$1,
            valA: a.$2,
            dispA: a.$3,
            exprB: b.$1,
            valB: b.$2,
            dispB: b.$3,
            topicKey: 'radians',
          );
        });
    }
  }

  MathQuestion _genHigh2Formula(AppLanguage lang) {
    final sinC = lang.sinCmd;
    final formulas = [
      (
        '$sinC(\\alpha + \\beta) = $sinC\\alpha\\cos\\beta + \\cos\\alpha$sinC\\beta',
        '$sinC(\\alpha + \\beta) = $sinC\\alpha\\cos\\beta - \\cos\\alpha$sinC\\beta',
        'add_thm',
        '+ cosα sinβ',
      ),
      (
        '\\cos(\\alpha + \\beta) = \\cos\\alpha\\cos\\beta - $sinC\\alpha$sinC\\beta',
        '\\cos(\\alpha + \\beta) = \\cos\\alpha\\cos\\beta + $sinC\\alpha$sinC\\beta',
        'add_thm',
        '- sinα sinβ',
      ),
      (
        '\\cos 2\\alpha = 1 - 2$sinC^{2}\\alpha',
        '\\cos 2\\alpha = 1 + 2$sinC^{2}\\alpha',
        'trig_id',
        '1 - 2sin²α',
      ),
      (
        '\\log_{a}(xy) = \\log_{a}x + \\log_{a}y',
        '\\log_{a}(xy) = \\log_{a}x \\cdot \\log_{a}y',
        'log_rule',
        'log_a(x) + log_a(y)',
      ),
      (
        '\\log_{a} b = \\frac{\\log_{c} b}{\\log_{c} a}',
        '\\log_{a} b = \\frac{\\log_{c} a}{\\log_{c} b}',
        'log_rule',
        'log_c(b) / log_c(a)',
      ),
      (
        '\\sum_{k=1}^{n} k = \\frac{n(n+1)}{2}',
        '\\sum_{k=1}^{n} k = \\frac{n(n-1)}{2}',
        'calc_rule',
        'n(n+1)/2',
      ),
      (
        '(x^{n})\' = nx^{n-1}',
        '(x^{n})\' = nx^{n}',
        'calc_rule',
        'nx^(n-1)',
      ),
    ];
    final f = formulas[_rng.nextInt(formulas.length)];
    return _buildFormula(
      lang: lang,
      correctExpr: f.$1,
      wrongExpr: f.$2,
      explanationKey: f.$3,
      formulaPreview: f.$4,
      topicKey: 'calc2_formula',
    );
  }

  // ===========================================================================
  // 高校3年：定積分の大小・極限・e^π vs π^e・数III公式 (国別ln/log対応)
  // ===========================================================================
  MathQuestion _genHigh3(int tier, AppLanguage lang) {
    if (_rng.nextDouble() < 0.48) {
      return _genHigh3Formula(lang);
    }

    final sinC = lang.sinCmd;
    final lnC = lang.lnCmd;
    final lnLabel = lang.usesJapaneseLogNatural ? 'log' : 'ln';

    final pick = _rng.nextInt(3);
    switch (pick) {
      case 0:
        final integrals = [
          ('\\int_{0}^{1} x^{2}\\,dx', 1 / 3, '1/3'),
          ('\\int_{0}^{1} x^{3}\\,dx', 1 / 4, '1/4'),
          ('\\int_{0}^{1} \\sqrt{x}\\,dx', 2 / 3, '2/3'),
          ('\\int_{0}^{1} x\\,dx', 0.5, '1/2'),
          ('\\int_{0}^{1} e^{x}\\,dx', e - 1, 'e - 1'),
          ('\\int_{1}^{e} \\frac{1}{x}\\,dx', 1.0, '1'),
          ('\\int_{0}^{1} \\frac{1}{x+1}\\,dx', log(2), '$lnLabel 2'),
          ('\\int_{0}^{\\pi/2} 2$sinC x\\,dx', 2.0, '2'),
          ('\\int_{0}^{\\pi} $sinC x\\,dx', 2.0, '2'),
          ('\\int_{0}^{1} 4x^{3}\\,dx', 1.0, '1'),
        ];
        return _retryUntilDistinct(lang, () {
          final a = integrals[_rng.nextInt(integrals.length)];
          final b = integrals[_rng.nextInt(integrals.length)];
          if ((a.$2 - b.$2).abs() < 0.05) return null;
          return _buildCompare(
            lang: lang,
            exprA: a.$1,
            valA: a.$2,
            dispA: a.$3,
            exprB: b.$1,
            valB: b.$2,
            dispB: b.$3,
            topicKey: 'def_int',
          );
        });

      case 1:
        final values = [
          ('e^{\\pi}', exp(pi), _fmtDec(23.14, lang)),
          ('\\pi^{e}', pow(pi, e).toDouble(), _fmtDec(22.46, lang)),
          ('e^{2}', exp(2), _fmtDec(7.39, lang)),
          ('\\pi^{2}', pi * pi, _fmtDec(9.87, lang)),
          ('\\lim_{x\\to 0} \\frac{$sinC 3x}{x}', 3.0, '3'),
          ('e', e, _fmtDec(2.72, lang)),
          ('\\pi', pi, _fmtDec(3.14, lang)),
          ('|3 + 4i|', 5.0, '5'),
          ('\\sqrt{24}', sqrt(24), _fmtDec(4.90, lang)),
          ('\\lim_{n\\to\\infty} (1 + \\frac{1}{n})^{n}', e, _fmtDec(2.72, lang)),
        ];
        return _retryUntilDistinct(lang, () {
          final a = values[_rng.nextInt(values.length)];
          final b = values[_rng.nextInt(values.length)];
          if ((a.$2 - b.$2).abs() < 0.15) return null;
          if (tier >= 2 && (a.$2 - b.$2).abs() > 10.0) return null;
          return _buildCompare(
            lang: lang,
            exprA: a.$1,
            valA: a.$2,
            dispA: a.$3,
            exprB: b.$1,
            valB: b.$2,
            dispB: b.$3,
            topicKey: 'limits_const',
          );
        });

      default:
        return _retryUntilDistinct(lang, () {
          final k = _randRange(2, 4);
          final valA = exp(1) - 1;
          final valB = k == 2 ? 2.0 : (k == 3 ? 1.5 : 1.8);
          return _buildCompare(
            lang: lang,
            exprA: '\\int_{0}^{1} e^{x}\\,dx',
            valA: valA,
            dispA: 'e-1',
            exprB: _fmtDec(valB, lang),
            valB: valB,
            dispB: _fmtDec(valB, lang),
            topicKey: 'def_int',
          );
        });
    }
  }

  MathQuestion _genHigh3Formula(AppLanguage lang) {
    final sinC = lang.sinCmd;
    final tanC = lang.tanCmd;
    final lnC = lang.lnCmd;
    final lnLabel = lang.usesJapaneseLogNatural ? 'log' : 'ln';

    final formulas = [
      (
        '(a^{x})\' = a^{x} $lnC a',
        '(a^{x})\' = a^{x}',
        'calc_rule',
        'a^x $lnLabel a',
      ),
      (
        '(\\log_{a} x)\' = \\frac{1}{x $lnC a}',
        '(\\log_{a} x)\' = \\frac{1}{x}',
        'calc_rule',
        '1 / (x $lnLabel a)',
      ),
      (
        '(\\cos x)\' = -$sinC x',
        '(\\cos x)\' = $sinC x',
        'calc_rule',
        '-sin x',
      ),
      (
        '($tanC x)\' = \\frac{1}{\\cos^{2} x}',
        '($tanC x)\' = -\\frac{1}{\\cos^{2} x}',
        'calc_rule',
        '1 / cos²x',
      ),
      (
        '\\int \\frac{1}{x}\\,dx = $lnC|x| + C',
        '\\int \\frac{1}{x}\\,dx = -\\frac{1}{x^{2}} + C',
        'calc_rule',
        '$lnLabel|x| + C',
      ),
      (
        '\\lim_{x\\to 0} \\frac{$sinC x}{x} = 1',
        '\\lim_{x\\to 0} \\frac{$sinC x}{x} = 0',
        'calc_rule',
        '= 1',
      ),
      (
        '\\int $sinC x\\,dx = -\\cos x + C',
        '\\int $sinC x\\,dx = \\cos x + C',
        'calc_rule',
        '-cos x + C',
      ),
      (
        '(f(g(x)))\' = f\'(g(x))g\'(x)',
        '(f(g(x)))\' = f\'(g(x))',
        'calc_rule',
        'f\'(g(x))g\'(x)',
      ),
    ];
    final f = formulas[_rng.nextInt(formulas.length)];
    return _buildFormula(
      lang: lang,
      correctExpr: f.$1,
      wrongExpr: f.$2,
      explanationKey: f.$3,
      formulaPreview: f.$4,
      topicKey: 'calc3_formula',
    );
  }

  // ===========================================================================
  // Helpers
  // ===========================================================================
  MathQuestion _retryUntilDistinct(
    AppLanguage lang,
    MathQuestion? Function() builder,
  ) {
    for (var i = 0; i < 40; i++) {
      final q = builder();
      if (q != null) return q;
    }
    return _buildCompare(
      lang: lang,
      exprA: '\\frac{3}{7}',
      valA: 3 / 7,
      dispA: '27/63',
      exprB: '\\frac{4}{9}',
      valB: 4 / 9,
      dispB: '28/63',
      topicKey: 'fractions',
    );
  }

  MathQuestion _buildCompare({
    required AppLanguage lang,
    required String exprA,
    required double valA,
    required String dispA,
    required String exprB,
    required double valB,
    required String dispB,
    required String topicKey,
  }) {
    final strings = AppStrings(lang);
    final swap = _rng.nextBool();
    final leftExpr = swap ? exprB : exprA;
    final rightExpr = swap ? exprA : exprB;
    final leftVal = swap ? valB : valA;
    final rightVal = swap ? valA : valB;
    final leftDisp = swap ? dispB : dispA;
    final rightDisp = swap ? dispA : dispB;

    final leftIsLarger = leftVal > rightVal;
    final correctSide = leftIsLarger ? AnswerSide.left : AnswerSide.right;

    return MathQuestion(
      mode: QuestionMode.compareLarger,
      prompt: strings.promptCompareLarger,
      leftExpr: leftExpr,
      rightExpr: rightExpr,
      correctSide: correctSide,
      explanation: strings.compareExplanation(
        leftDisp: leftDisp,
        rightDisp: rightDisp,
        leftIsLarger: leftIsLarger,
      ),
      topicTag: strings.topicTag(topicKey),
    );
  }

  MathQuestion _buildFormula({
    required AppLanguage lang,
    required String correctExpr,
    required String wrongExpr,
    required String explanationKey,
    required String formulaPreview,
    required String topicKey,
  }) {
    final strings = AppStrings(lang);
    final putCorrectLeft = _rng.nextBool();
    return MathQuestion(
      mode: QuestionMode.chooseFormula,
      prompt: strings.promptChooseFormula,
      leftExpr: putCorrectLeft ? correctExpr : wrongExpr,
      rightExpr: putCorrectLeft ? wrongExpr : correctExpr,
      correctSide: putCorrectLeft ? AnswerSide.left : AnswerSide.right,
      explanation: strings.formulaTip(explanationKey, formulaPreview),
      topicTag: strings.topicTag(topicKey),
    );
  }

  int _randRange(int min, int max) {
    if (max <= min) return min;
    return min + _rng.nextInt(max - min + 1);
  }

  int _gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final t = x % y;
      x = y;
      y = t;
    }
    return x == 0 ? 1 : x;
  }

  bool _isPerfectSquare(int n) {
    final r = sqrt(n).round();
    return r * r == n;
  }

  int _nonSquare(int n) {
    return _isPerfectSquare(n) ? n + 1 : n;
  }

  double _round6(double v) => (v * 1000000).round() / 1000000.0;

  String _fmtDec(double v, AppLanguage lang) {
    if ((v - v.roundToDouble()).abs() < 1e-6) {
      return v.round().toString();
    }
    final s = v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return lang.usesCommaDecimal ? s.replaceAll('.', ',') : s;
  }

  String _fmtSignedInt(int v) => v > 0 ? '+$v' : '$v';

  String _fmtFractionOrDec(int num, int den) {
    final g = _gcd(num, den);
    final rn = num ~/ g;
    final rd = den ~/ g;
    if (rd == 1) return '$rn';
    return '$rn/$rd';
  }
}
