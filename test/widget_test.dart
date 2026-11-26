import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:math_left_right/main.dart';
import 'package:math_left_right/models/game_item.dart';
import 'package:math_left_right/models/grade_level.dart';
import 'package:math_left_right/models/math_question.dart';
import 'package:math_left_right/services/question_generator.dart';
import 'package:math_left_right/widgets/math_expression_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QuestionGenerator', () {
    test('全8学年×複数ステージで有効かつ左右が異なる2択問題を生成できる', () {
      final generator = QuestionGenerator(random: Random(42));
      const sampleStages = [1, 25, 50, 75, 100];

      for (final grade in GradeLevel.values) {
        for (final stage in sampleStages) {
          for (var i = 0; i < 40; i++) {
            final q = generator.generate(grade, stage);
            expect(q.prompt, isNotEmpty);
            expect(q.leftExpr, isNotEmpty);
            expect(q.rightExpr, isNotEmpty);
            expect(q.leftExpr, isNot(equals(q.rightExpr)));
            expect(q.explanation, isNotEmpty);
            expect(q.topicTag, isNotEmpty);
          }
        }
      }
    });

    test('中3〜高3では大小比較モードと正誤判定モードの両方が出題される', () {
      final generator = QuestionGenerator(random: Random(7));
      for (final grade in [
        GradeLevel.junior3,
        GradeLevel.high1,
        GradeLevel.high2,
        GradeLevel.high3,
      ]) {
        final modes = <QuestionMode>{};
        for (var i = 0; i < 60; i++) {
          modes.add(generator.generate(grade, 50).mode);
        }
        expect(modes, contains(QuestionMode.compareLarger));
        expect(modes, contains(QuestionMode.chooseFormula));
      }
    });
  });

  group('PlayerProgress', () {
    test('全800ステージ構成・アイテム購入/装備・ステージ解放と永続化が動作する', () async {
      SharedPreferences.setMockInitialValues({});
      expect(GradeLevel.totalStages, 800);

      final progress = PlayerProgress();
      await progress.load();
      expect(progress.coins, PlayerProgress.initialCoins);
      expect(progress.unlockedStageFor(GradeLevel.elem5), 1);

      // アイテム購入と自動装備
      final bought = progress.toggleOrBuyItem(GameItemType.timeExtend);
      expect(bought, isTrue);
      expect(progress.coins, PlayerProgress.initialCoins - GameItemType.timeExtend.cost);
      expect(progress.isEquipped(GameItemType.timeExtend), isTrue);

      // バトル開始時に消費される
      final consumed = progress.consumeEquippedForRun();
      expect(consumed, contains(GameItemType.timeExtend));
      expect(progress.itemCount(GameItemType.timeExtend), 0);
      expect(progress.isEquipped(GameItemType.timeExtend), isFalse);

      // ステージクリアで次ステージ解放＆コイン増加
      final result = progress.recordStageEnd(
        grade: GradeLevel.elem5,
        stage: 1,
        cleared: true,
        score: 4200,
        correctCount: 10,
        wrongCount: 0,
        maxCombo: 10,
        remainingSeconds: 14.5,
      );
      expect(result.stars, 3);
      expect(result.unlockedNextStage, isTrue);
      expect(progress.unlockedStageFor(GradeLevel.elem5), 2);
      expect(progress.starsFor(GradeLevel.elem5, 1), 3);

      // 別インスタンスでロードして永続化を検証
      final reloaded = PlayerProgress();
      await reloaded.load();
      expect(reloaded.unlockedStageFor(GradeLevel.elem5), 2);
      expect(reloaded.starsFor(GradeLevel.elem5, 1), 3);
      expect(reloaded.bestScoreFor(GradeLevel.elem5, 1), 4200);
    });

    test('昇格エンドレスの制限時間(5秒/8秒/14秒)とハイスコア保存が動作する', () async {
      SharedPreferences.setMockInitialValues({});
      expect(GradeLevel.elem5.endlessSecondsPerQuestion, 5.0);
      expect(GradeLevel.elem6.endlessSecondsPerQuestion, 5.0);
      expect(GradeLevel.junior1.endlessSecondsPerQuestion, 8.0);
      expect(GradeLevel.junior2.endlessSecondsPerQuestion, 8.0);
      expect(GradeLevel.junior3.endlessSecondsPerQuestion, 8.0);
      expect(GradeLevel.high1.endlessSecondsPerQuestion, 14.0);
      expect(GradeLevel.high2.endlessSecondsPerQuestion, 14.0);
      expect(GradeLevel.high3.endlessSecondsPerQuestion, 14.0);

      final progress = PlayerProgress();
      await progress.load();
      expect(progress.endlessBestScore, 0);
      expect(progress.endlessBestRankLabel, '未挑戦');

      final res = progress.recordEndlessEnd(
        score: 12800,
        correctCount: 26,
        maxCombo: 14,
        reachedTierIndex: 8,
      );
      expect(res.isNewRecord, isTrue);
      expect(res.reachedLabel, '∞ ENDLESS');
      expect(progress.endlessBestScore, 12800);
      expect(progress.endlessBestRankLabel, '∞ ENDLESS');

      final reloaded = PlayerProgress();
      await reloaded.load();
      expect(reloaded.endlessBestScore, 12800);
      expect(reloaded.endlessBestCount, 26);
      expect(reloaded.endlessBestRankLabel, '∞ ENDLESS');
    });
  });

  group('UI & Widget tests', () {
    testWidgets('MathExpressionViewが分数・累乗・平方根・対数・定積分を描画できる', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                MathExpressionView(expression: r'\frac{3}{7}'),
                MathExpressionView(expression: r'(-3)^{2}'),
                MathExpressionView(expression: r'\sqrt{50}'),
                MathExpressionView(expression: r'\log_{2} 8'),
                MathExpressionView(expression: r'\int_{0}^{1} e^{x}\,dx'),
                MathExpressionView(
                  expression: r'(a + b)^{3} = a^{3} + 3a^{2}b + 3ab^{2} + b^{3}',
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ホーム画面からバトル画面を起動して左右カードをタップできる', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final progress = PlayerProgress();
      await progress.load();

      await tester.pumpWidget(MathLeftRightApp(progress: progress));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('右左どっち？MATH'), findsOneWidget);
      expect(find.text('小学5年'), findsOneWidget);
      expect(find.text('小5 STAGE 1  バトル開始！'), findsOneWidget);

      await tester.tap(find.text('小5 STAGE 1  バトル開始！'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('LEFT'), findsOneWidget);
      expect(find.text('RIGHT'), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);

      // LEFTカードをタップして例外が出ないことを確認
      await tester.tap(find.text('LEFT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ホーム画面のハイスコア表示から昇格エンドレス画面へ遷移できる', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final progress = PlayerProgress();
      await progress.load();
      progress.recordEndlessEnd(
        score: 5400,
        correctCount: 12,
        maxCombo: 6,
        reachedTierIndex: 4,
      );

      await tester.pumpWidget(MathLeftRightApp(progress: progress));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('小5→高3 昇格エンドレス'), findsOneWidget);
      expect(find.text('5400'), findsOneWidget);

      await tester.tap(find.text('小5→高3 昇格エンドレス'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('BEST 5400'), findsOneWidget);
      expect(find.text('小学5年 (5秒/問)'), findsOneWidget);
      expect(find.text('LEFT'), findsOneWidget);

      await tester.tap(find.text('LEFT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  });
}
