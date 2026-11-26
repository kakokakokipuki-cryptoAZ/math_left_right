import 'dart:ui';

import '../models/game_item.dart';
import '../models/grade_level.dart';

/// 対応8言語＆国別数式ルール
enum AppLanguage {
  ja(
    code: 'ja',
    nativeName: '日本語',
    flag: '🇯🇵',
    shortCode: 'JP',
    usesCommaDecimal: false,
    usesColonDivision: false,
    usesSenTg: false,
    usesJapaneseLogNatural: true,
  ),
  en(
    code: 'en',
    nativeName: 'English',
    flag: '🇺🇸',
    shortCode: 'EN',
    usesCommaDecimal: false,
    usesColonDivision: false,
    usesSenTg: false,
    usesJapaneseLogNatural: false,
  ),
  ko(
    code: 'ko',
    nativeName: '한국어',
    flag: '🇰🇷',
    shortCode: 'KR',
    usesCommaDecimal: false,
    usesColonDivision: false,
    usesSenTg: false,
    usesJapaneseLogNatural: false,
  ),
  zh(
    code: 'zh',
    nativeName: '中文',
    flag: '🇨🇳',
    shortCode: 'CN',
    usesCommaDecimal: false,
    usesColonDivision: false,
    usesSenTg: false,
    usesJapaneseLogNatural: false,
  ),
  fr(
    code: 'fr',
    nativeName: 'Français',
    flag: '🇫🇷',
    shortCode: 'FR',
    usesCommaDecimal: true,
    usesColonDivision: true,
    usesSenTg: false,
    usesJapaneseLogNatural: false,
  ),
  es(
    code: 'es',
    nativeName: 'Español',
    flag: '🇪🇸',
    shortCode: 'ES',
    usesCommaDecimal: true,
    usesColonDivision: true,
    usesSenTg: true,
    usesJapaneseLogNatural: false,
  ),
  it(
    code: 'it',
    nativeName: 'Italiano',
    flag: '🇮🇹',
    shortCode: 'IT',
    usesCommaDecimal: true,
    usesColonDivision: true,
    usesSenTg: true,
    usesJapaneseLogNatural: false,
  ),
  hi(
    code: 'hi',
    nativeName: 'हिन्दी',
    flag: '🇮🇳',
    shortCode: 'IN',
    usesCommaDecimal: false,
    usesColonDivision: false,
    usesSenTg: false,
    usesJapaneseLogNatural: false,
  );

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.flag,
    required this.shortCode,
    required this.usesCommaDecimal,
    required this.usesColonDivision,
    required this.usesSenTg,
    required this.usesJapaneseLogNatural,
  });

  final String code;
  final String nativeName;
  final String flag;
  final String shortCode;

  /// フランス・スペイン・イタリアでは小数点にカンマ（0,25）を使用
  final bool usesCommaDecimal;

  /// フランス・スペイン・イタリアでは除算記号にコロン（:）を使用
  final bool usesColonDivision;

  /// スペイン・イタリアでは三角関数に sen / tg を使用
  final bool usesSenTg;

  /// 日本の高校数学では自然対数に log（海外は ln）を使用
  final bool usesJapaneseLogNatural;

  String get decimalPoint => usesCommaDecimal ? ',' : '.';
  String get divCommand => usesColonDivision ? ':' : r'\div';
  String get sinCmd => usesSenTg ? r'\sen' : r'\sin';
  String get tanCmd => usesSenTg ? r'\tg' : r'\tan';
  String get lnCmd => usesJapaneseLogNatural ? r'\log' : r'\ln';

  static AppLanguage fromCode(String code) {
    return AppLanguage.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AppLanguage.ja,
    );
  }

  static AppLanguage detectSystemDefault() {
    final sysCode = PlatformDispatcher.instance.locale.languageCode;
    return fromCode(sysCode);
  }
}

/// 8言語対応UI・問題テキスト集
class AppStrings {
  const AppStrings(this.lang);

  final AppLanguage lang;

  String _pick(Map<AppLanguage, String> map) => map[lang] ?? map[AppLanguage.en]!;

  String get appTitle => _pick({
        AppLanguage.ja: '右左どっち？MATH',
        AppLanguage.en: 'LEFT or RIGHT? MATH',
        AppLanguage.ko: '왼쪽? 오른쪽? MATH',
        AppLanguage.zh: '选左还是右？MATH',
        AppLanguage.fr: 'GAUCHE ou DROITE ?',
        AppLanguage.es: '¿IZQ o DER? MATH',
        AppLanguage.it: 'SX o DX? MATH',
        AppLanguage.hi: 'बाएँ या दाएँ? MATH',
      });

  String get chooseLanguageTitle => _pick({
        AppLanguage.ja: '言語・数式表記を選択',
        AppLanguage.en: 'Language & Math Style',
        AppLanguage.ko: '언어 및 수식 표기',
        AppLanguage.zh: '选择语言与数学符号',
        AppLanguage.fr: 'Langue & Notation',
        AppLanguage.es: 'Idioma y Notación',
        AppLanguage.it: 'Lingua e Notazione',
        AppLanguage.hi: 'भाषा और गणित शैली',
      });

  String mathStyleSummary(AppLanguage target) => switch (target) {
        AppLanguage.ja => '小数点 .  / ÷ / sin·tan / log',
        AppLanguage.en => 'Decimal . / ÷ / sin·tan / ln',
        AppLanguage.ko => '소수점 . / ÷ / sin·tan / ln',
        AppLanguage.zh => '小数点 . / ÷ / sin·tan / ln',
        AppLanguage.fr => 'Virgule , / : / sin·tan / ln',
        AppLanguage.es => 'Coma , / : / sen·tg / ln',
        AppLanguage.it => 'Virgola , / : / sen·tg / ln',
        AppLanguage.hi => 'Decimal . / ÷ / sin·tan / ln',
      };

  String get endlessTitle => _pick({
        AppLanguage.ja: '小5→高3 昇格エンドレス',
        AppLanguage.en: 'G5→G12 Endless Rush',
        AppLanguage.ko: '초5→고3 승급 엔드리스',
        AppLanguage.zh: '小5→高3 晋级无尽模式',
        AppLanguage.fr: 'Rush Infini CM2→Term',
        AppLanguage.es: 'Modo Infinito 5°→12°',
        AppLanguage.it: 'Sfida Infinita 5ª→12ª',
        AppLanguage.hi: 'कक्षा 5→12 एंडलेस रश',
      });

  String endlessSubtitle(String bestRank, int bestCount) => _pick({
        AppLanguage.ja: '小5秒・中8秒・高14秒 → ∞ | 最高 $bestRank ($bestCount問)',
        AppLanguage.en: '5s / 8s / 14s → ∞ | Best: $bestRank ($bestCount Q)',
        AppLanguage.ko: '초5초·중8초·고14초 → ∞ | 최고 $bestRank ($bestCount문제)',
        AppLanguage.zh: '小5秒·中8秒·高14秒 → ∞ | 最高 $bestRank ($bestCount题)',
        AppLanguage.fr: '5s / 8s / 14s → ∞ | Record: $bestRank ($bestCount)',
        AppLanguage.es: '5s / 8s / 14s → ∞ | Mejor: $bestRank ($bestCount)',
        AppLanguage.it: '5s / 8s / 14s → ∞ | Top: $bestRank ($bestCount)',
        AppLanguage.hi: '5s / 8s / 14s → ∞ | सर्वश्रेष्ठ: $bestRank ($bestCount)',
      });

  String get hiScoreLabel => 'HI-SCORE';

  String get unchallenged => _pick({
        AppLanguage.ja: '未挑戦',
        AppLanguage.en: 'None',
        AppLanguage.ko: '미도전',
        AppLanguage.zh: '未挑战',
        AppLanguage.fr: 'Aucun',
        AppLanguage.es: 'N/A',
        AppLanguage.it: 'N/A',
        AppLanguage.hi: 'कोई नहीं',
      });

  String gradeTitle(GradeLevel g) => switch (g) {
        GradeLevel.elem5 => _pick({
            AppLanguage.ja: '小学5年',
            AppLanguage.en: 'Grade 5',
            AppLanguage.ko: '초등 5학년',
            AppLanguage.zh: '小学五年级',
            AppLanguage.fr: 'CM2 (5e)',
            AppLanguage.es: '5.º Prim.',
            AppLanguage.it: '5ª Elem.',
            AppLanguage.hi: 'कक्षा 5',
          }),
        GradeLevel.elem6 => _pick({
            AppLanguage.ja: '小学6年',
            AppLanguage.en: 'Grade 6',
            AppLanguage.ko: '초등 6학년',
            AppLanguage.zh: '小学六年级',
            AppLanguage.fr: '6e',
            AppLanguage.es: '6.º Prim.',
            AppLanguage.it: '1ª Media',
            AppLanguage.hi: 'कक्षा 6',
          }),
        GradeLevel.junior1 => _pick({
            AppLanguage.ja: '中学1年',
            AppLanguage.en: 'Grade 7',
            AppLanguage.ko: '중학 1학년',
            AppLanguage.zh: '初中一年级',
            AppLanguage.fr: '5e',
            AppLanguage.es: '1.º ESO',
            AppLanguage.it: '2ª Media',
            AppLanguage.hi: 'कक्षा 7',
          }),
        GradeLevel.junior2 => _pick({
            AppLanguage.ja: '中学2年',
            AppLanguage.en: 'Grade 8',
            AppLanguage.ko: '중학 2학년',
            AppLanguage.zh: '初中二年级',
            AppLanguage.fr: '4e',
            AppLanguage.es: '2.º ESO',
            AppLanguage.it: '3ª Media',
            AppLanguage.hi: 'कक्षा 8',
          }),
        GradeLevel.junior3 => _pick({
            AppLanguage.ja: '中学3年',
            AppLanguage.en: 'Grade 9',
            AppLanguage.ko: '중학 3학년',
            AppLanguage.zh: '初中三年级',
            AppLanguage.fr: '3e',
            AppLanguage.es: '3.º ESO',
            AppLanguage.it: '1ª Sup.',
            AppLanguage.hi: 'कक्षा 9',
          }),
        GradeLevel.high1 => _pick({
            AppLanguage.ja: '高校1年',
            AppLanguage.en: 'Grade 10',
            AppLanguage.ko: '고등 1학년',
            AppLanguage.zh: '高中一年级',
            AppLanguage.fr: '2nde',
            AppLanguage.es: '4.º ESO',
            AppLanguage.it: '2ª-3ª Sup.',
            AppLanguage.hi: 'कक्षा 10',
          }),
        GradeLevel.high2 => _pick({
            AppLanguage.ja: '高校2年',
            AppLanguage.en: 'Grade 11',
            AppLanguage.ko: '고등 2학년',
            AppLanguage.zh: '高中二年级',
            AppLanguage.fr: '1ère',
            AppLanguage.es: '1.º Bach.',
            AppLanguage.it: '4ª Sup.',
            AppLanguage.hi: 'कक्षा 11',
          }),
        GradeLevel.high3 => _pick({
            AppLanguage.ja: '高校3年',
            AppLanguage.en: 'Grade 12',
            AppLanguage.ko: '고등 3학년',
            AppLanguage.zh: '高中三年级',
            AppLanguage.fr: 'Terminale',
            AppLanguage.es: '2.º Bach.',
            AppLanguage.it: '5ª Sup.',
            AppLanguage.hi: 'कक्षा 12',
          }),
      };

  String gradeShort(GradeLevel g) => switch (g) {
        GradeLevel.elem5 => _pick({
            AppLanguage.ja: '小5',
            AppLanguage.en: 'G5',
            AppLanguage.ko: '초5',
            AppLanguage.zh: '小5',
            AppLanguage.fr: 'CM2',
            AppLanguage.es: '5°',
            AppLanguage.it: '5ªE',
            AppLanguage.hi: 'क5',
          }),
        GradeLevel.elem6 => _pick({
            AppLanguage.ja: '小6',
            AppLanguage.en: 'G6',
            AppLanguage.ko: '초6',
            AppLanguage.zh: '小6',
            AppLanguage.fr: '6e',
            AppLanguage.es: '6°',
            AppLanguage.it: '1ªM',
            AppLanguage.hi: 'क6',
          }),
        GradeLevel.junior1 => _pick({
            AppLanguage.ja: '中1',
            AppLanguage.en: 'G7',
            AppLanguage.ko: '중1',
            AppLanguage.zh: '初1',
            AppLanguage.fr: '5e',
            AppLanguage.es: '7°',
            AppLanguage.it: '2ªM',
            AppLanguage.hi: 'क7',
          }),
        GradeLevel.junior2 => _pick({
            AppLanguage.ja: '中2',
            AppLanguage.en: 'G8',
            AppLanguage.ko: '중2',
            AppLanguage.zh: '初2',
            AppLanguage.fr: '4e',
            AppLanguage.es: '8°',
            AppLanguage.it: '3ªM',
            AppLanguage.hi: 'क8',
          }),
        GradeLevel.junior3 => _pick({
            AppLanguage.ja: '中3',
            AppLanguage.en: 'G9',
            AppLanguage.ko: '중3',
            AppLanguage.zh: '初3',
            AppLanguage.fr: '3e',
            AppLanguage.es: '9°',
            AppLanguage.it: '1ªS',
            AppLanguage.hi: 'क9',
          }),
        GradeLevel.high1 => _pick({
            AppLanguage.ja: '高1',
            AppLanguage.en: 'G10',
            AppLanguage.ko: '고1',
            AppLanguage.zh: '高1',
            AppLanguage.fr: '2nd',
            AppLanguage.es: '10°',
            AppLanguage.it: '2ªS',
            AppLanguage.hi: 'क10',
          }),
        GradeLevel.high2 => _pick({
            AppLanguage.ja: '高2',
            AppLanguage.en: 'G11',
            AppLanguage.ko: '고2',
            AppLanguage.zh: '高2',
            AppLanguage.fr: '1re',
            AppLanguage.es: '11°',
            AppLanguage.it: '4ªS',
            AppLanguage.hi: 'क11',
          }),
        GradeLevel.high3 => _pick({
            AppLanguage.ja: '高3',
            AppLanguage.en: 'G12',
            AppLanguage.ko: '고3',
            AppLanguage.zh: '高3',
            AppLanguage.fr: 'Tle',
            AppLanguage.es: '12°',
            AppLanguage.it: '5ªS',
            AppLanguage.hi: 'क12',
          }),
      };

  String gradeSubtitle(GradeLevel g) => switch (g) {
        GradeLevel.elem5 => _pick({
            AppLanguage.ja: '小数・分数・割合',
            AppLanguage.en: 'Decimals & Fractions',
            AppLanguage.ko: '소수·분수·백분율',
            AppLanguage.zh: '小数·分数·百分比',
            AppLanguage.fr: 'Décimaux & Fractions',
            AppLanguage.es: 'Decimales y Fracciones',
            AppLanguage.it: 'Decimali e Frazioni',
            AppLanguage.hi: 'दशमलव और भिन्न',
          }),
        GradeLevel.elem6 => _pick({
            AppLanguage.ja: '分数の乗除・約分',
            AppLanguage.en: 'Fraction × ÷ Ops',
            AppLanguage.ko: '분수의 곱셈·나눗셈',
            AppLanguage.zh: '分数乘除与大小',
            AppLanguage.fr: 'Opérations Fractions',
            AppLanguage.es: 'Fracciones × :',
            AppLanguage.it: 'Frazioni × :',
            AppLanguage.hi: 'भिन्न गुणा व भाग',
          }),
        GradeLevel.junior1 => _pick({
            AppLanguage.ja: '正負の数・累乗の罠',
            AppLanguage.en: 'Negatives & Powers',
            AppLanguage.ko: '음수와 거듭제곱 함정',
            AppLanguage.zh: '正负数与乘方陷阱',
            AppLanguage.fr: 'Relatifs & Puissances',
            AppLanguage.es: 'Negativos y Potencias',
            AppLanguage.it: 'Negativi e Potenze',
            AppLanguage.hi: 'ऋणात्मक और घात',
          }),
        GradeLevel.junior2 => _pick({
            AppLanguage.ja: '指数法則・一次関数',
            AppLanguage.en: 'Exponents & Linear',
            AppLanguage.ko: '지수법칙·일차함수',
            AppLanguage.zh: '幂运算与一次函数',
            AppLanguage.fr: 'Exposants & Fonctions',
            AppLanguage.es: 'Exponentes y Lineales',
            AppLanguage.it: 'Esponenti e Lineari',
            AppLanguage.hi: 'घातांक और रैखिक',
          }),
        GradeLevel.junior3 => _pick({
            AppLanguage.ja: '平方根・展開・因数分解',
            AppLanguage.en: 'Roots & Factoring',
            AppLanguage.ko: '제곱근·전개·인수분해',
            AppLanguage.zh: '平方根·展开·因式分解',
            AppLanguage.fr: 'Racines & Identités',
            AppLanguage.es: 'Raíces y Factorización',
            AppLanguage.it: 'Radici e Scomposizione',
            AppLanguage.hi: 'वर्गमूल और गुणनखंड',
          }),
        GradeLevel.high1 => _pick({
            AppLanguage.ja: '3乗公式・三角比',
            AppLanguage.en: 'Cubics & Trig Ratios',
            AppLanguage.ko: '세제곱 공식·삼각비',
            AppLanguage.zh: '立方公式与三角比',
            AppLanguage.fr: 'Cubes & Trigonométrie',
            AppLanguage.es: 'Cúbicas y Trigonometría',
            AppLanguage.it: 'Cubi e Trigonometria',
            AppLanguage.hi: 'घन सूत्र और त्रिकोणमिति',
          }),
        GradeLevel.high2 => _pick({
            AppLanguage.ja: '対数・弧度法・微分積分',
            AppLanguage.en: 'Logs & Calculus II',
            AppLanguage.ko: '로그·호도법·미적분',
            AppLanguage.zh: '对数·弧度制·微积分',
            AppLanguage.fr: 'Logarithmes & Intégrales',
            AppLanguage.es: 'Logaritmos y Cálculo',
            AppLanguage.it: 'Logaritmi e Calcolo',
            AppLanguage.hi: 'लघुगणक और कलन',
          }),
        GradeLevel.high3 => _pick({
            AppLanguage.ja: '極限・定積分・数III',
            AppLanguage.en: 'Limits & Definite ∫',
            AppLanguage.ko: '극한·정적분·미적분III',
            AppLanguage.zh: '极限与定积分',
            AppLanguage.fr: 'Limites & Intégrales',
            AppLanguage.es: 'Límites e Integrales',
            AppLanguage.it: 'Limiti e Integrali',
            AppLanguage.hi: 'सीमाएँ और समाकलन',
          }),
      };

  String itemShort(GameItemType item) => switch (item) {
        GameItemType.timeExtend => _pick({
            AppLanguage.ja: '+5秒',
            AppLanguage.en: '+5s',
            AppLanguage.ko: '+5초',
            AppLanguage.zh: '+5秒',
            AppLanguage.fr: '+5s',
            AppLanguage.es: '+5s',
            AppLanguage.it: '+5s',
            AppLanguage.hi: '+5से',
          }),
        GameItemType.scoreBoost => _pick({
            AppLanguage.ja: 'スコア2倍',
            AppLanguage.en: 'Score ×2',
            AppLanguage.ko: '점수 2배',
            AppLanguage.zh: '双倍分数',
            AppLanguage.fr: 'Score ×2',
            AppLanguage.es: 'Puntos ×2',
            AppLanguage.it: 'Punti ×2',
            AppLanguage.hi: 'स्कोर ×2',
          }),
        GameItemType.shield => _pick({
            AppLanguage.ja: 'シールド',
            AppLanguage.en: 'Shield',
            AppLanguage.ko: '실드',
            AppLanguage.zh: '护盾',
            AppLanguage.fr: 'Bouclier',
            AppLanguage.es: 'Escudo',
            AppLanguage.it: 'Scudo',
            AppLanguage.hi: 'शील्ड',
          }),
      };

  String itemEquipped(int count) => _pick({
        AppLanguage.ja: '装備ON (×$count)',
        AppLanguage.en: 'ON (×$count)',
        AppLanguage.ko: '장착ON (×$count)',
        AppLanguage.zh: '已装备 (×$count)',
        AppLanguage.fr: 'ACTIF (×$count)',
        AppLanguage.es: 'ON (×$count)',
        AppLanguage.it: 'ON (×$count)',
        AppLanguage.hi: 'चालू (×$count)',
      });

  String itemOwned(int count) => _pick({
        AppLanguage.ja: '所持 ×$count',
        AppLanguage.en: 'Owned ×$count',
        AppLanguage.ko: '보유 ×$count',
        AppLanguage.zh: '拥有 ×$count',
        AppLanguage.fr: 'Stock ×$count',
        AppLanguage.es: 'Tienes ×$count',
        AppLanguage.it: 'Hai ×$count',
        AppLanguage.hi: 'पास ×$count',
      });

  String itemCost(int cost) => _pick({
        AppLanguage.ja: '$cost コイン',
        AppLanguage.en: '$cost Coins',
        AppLanguage.ko: '$cost 코인',
        AppLanguage.zh: '$cost 金币',
        AppLanguage.fr: '$cost Pièces',
        AppLanguage.es: '$cost Mon.',
        AppLanguage.it: '$cost Mon.',
        AppLanguage.hi: '$cost सिक्के',
      });

  String notEnoughCoins(int cost) => _pick({
        AppLanguage.ja: 'コインが足りません（$cost枚必要）',
        AppLanguage.en: 'Not enough coins (need $cost)',
        AppLanguage.ko: '코인이 부족합니다 ($cost개 필요)',
        AppLanguage.zh: '金币不足（需要 $cost 枚）',
        AppLanguage.fr: 'Pièces insuffisantes ($cost requis)',
        AppLanguage.es: 'Faltan monedas (necesitas $cost)',
        AppLanguage.it: 'Monete insufficienti (servono $cost)',
        AppLanguage.hi: 'सिक्के कम हैं ($cost चाहिए)',
      });

  String battleStartButton(GradeLevel g, int stage) => _pick({
        AppLanguage.ja: '${gradeShort(g)} STAGE $stage  バトル開始！',
        AppLanguage.en: '${gradeShort(g)} STAGE $stage  BATTLE START!',
        AppLanguage.ko: '${gradeShort(g)} STAGE $stage  배틀 시작!',
        AppLanguage.zh: '${gradeShort(g)} STAGE $stage  开始挑战！',
        AppLanguage.fr: '${gradeShort(g)} NIVEAU $stage  JOUER !',
        AppLanguage.es: '${gradeShort(g)} NIVEL $stage  ¡A JUGAR!',
        AppLanguage.it: '${gradeShort(g)} LIVELLO $stage  INIZIA!',
        AppLanguage.hi: '${gradeShort(g)} चरण $stage  शुरू करें!',
      });

  String get promptCompareLarger => _pick({
        AppLanguage.ja: '大きい方を選べ！',
        AppLanguage.en: 'Pick the LARGER!',
        AppLanguage.ko: '더 큰 쪽을 고르세요!',
        AppLanguage.zh: '选出更大的！',
        AppLanguage.fr: 'Choisis le PLUS GRAND !',
        AppLanguage.es: '¡Elige el MAYOR!',
        AppLanguage.it: 'Scegli il MAGGIORE!',
        AppLanguage.hi: 'बड़ा मान चुनें!',
      });

  String get promptChooseFormula => _pick({
        AppLanguage.ja: '正しい式・公式を選べ！',
        AppLanguage.en: 'Pick the TRUE formula!',
        AppLanguage.ko: '올바른 식을 고르세요!',
        AppLanguage.zh: '选出正确的公式！',
        AppLanguage.fr: 'Choisis la VRAIE formule !',
        AppLanguage.es: '¡Elige la fórmula CORRECTA!',
        AppLanguage.it: 'Scegli la formula VERA!',
        AppLanguage.hi: 'सही सूत्र चुनें!',
      });

  String get tapLeftHint => _pick({
        AppLanguage.ja: '◀ タップ',
        AppLanguage.en: '◀ TAP',
        AppLanguage.ko: '◀ 탭',
        AppLanguage.zh: '◀ 点击',
        AppLanguage.fr: '◀ TAP',
        AppLanguage.es: '◀ TOCA',
        AppLanguage.it: '◀ TOCCA',
        AppLanguage.hi: '◀ टैप',
      });

  String get tapRightHint => _pick({
        AppLanguage.ja: 'タップ ▶',
        AppLanguage.en: 'TAP ▶',
        AppLanguage.ko: '탭 ▶',
        AppLanguage.zh: '点击 ▶',
        AppLanguage.fr: 'TAP ▶',
        AppLanguage.es: 'TOCA ▶',
        AppLanguage.it: 'TOCCA ▶',
        AppLanguage.hi: 'टैप ▶',
      });

  String remainingToClear(int n) => _pick({
        AppLanguage.ja: 'あと $n 問でステージクリア！',
        AppLanguage.en: '$n more to clear stage!',
        AppLanguage.ko: '클리어까지 $n문제!',
        AppLanguage.zh: '再答对 $n 题即可通关！',
        AppLanguage.fr: 'Plus que $n pour réussir !',
        AppLanguage.es: '¡Faltan $n para superar!',
        AppLanguage.it: 'Mancano $n per completare!',
        AppLanguage.hi: 'पूरा करने के लिए $n और!',
      });

  String endlessFooter(bool isEndless, int leftInGrade, int totalCorrect) {
    if (isEndless) {
      return _pick({
        AppLanguage.ja: '∞ エンドレス記録更新中！ ($totalCorrect問)',
        AppLanguage.en: '∞ ENDLESS RUSH! ($totalCorrect solved)',
        AppLanguage.ko: '∞ 엔드리스 기록 도전 중! ($totalCorrect문제)',
        AppLanguage.zh: '∞ 无尽模式冲刺中！($totalCorrect题)',
        AppLanguage.fr: '∞ MODE INFINI ! ($totalCorrect résolus)',
        AppLanguage.es: '∞ ¡MODO INFINITO! ($totalCorrect)',
        AppLanguage.it: '∞ MODALITÀ INFINITA! ($totalCorrect)',
        AppLanguage.hi: '∞ एंडलेस रश! ($totalCorrect हल)',
      });
    }
    return _pick({
      AppLanguage.ja: '次の学年まであと $leftInGrade 問（現在 $totalCorrect 問突破）',
      AppLanguage.en: '$leftInGrade more to level up ($totalCorrect solved)',
      AppLanguage.ko: '다음 학년까지 $leftInGrade문제 ($totalCorrect문제 돌파)',
      AppLanguage.zh: '距离下一级还差 $leftInGrade 题（已过 $totalCorrect 题）',
      AppLanguage.fr: '$leftInGrade avant niveau suivant ($totalCorrect)',
      AppLanguage.es: '$leftInGrade más para subir ($totalCorrect)',
      AppLanguage.it: '$leftInGrade per salire di livello ($totalCorrect)',
      AppLanguage.hi: 'अगले स्तर तक $leftInGrade और ($totalCorrect हल)',
    });
  }

  String secPerQuestion(int sec) => _pick({
        AppLanguage.ja: '$sec秒/問',
        AppLanguage.en: '${sec}s/Q',
        AppLanguage.ko: '$sec초/문제',
        AppLanguage.zh: '$sec秒/题',
        AppLanguage.fr: '${sec}s/Q',
        AppLanguage.es: '${sec}s/P',
        AppLanguage.it: '${sec}s/D',
        AppLanguage.hi: '${sec}s/प्र',
      });

  String levelUpBanner(GradeLevel g, int sec) => _pick({
        AppLanguage.ja: '🔥 LEVEL UP! ${gradeTitle(g)}（${sec}秒/問）',
        AppLanguage.en: '🔥 LEVEL UP! ${gradeTitle(g)} (${sec}s/Q)',
        AppLanguage.ko: '🔥 LEVEL UP! ${gradeTitle(g)} ($sec초/문제)',
        AppLanguage.zh: '🔥 晋级！${gradeTitle(g)}（$sec秒/题）',
        AppLanguage.fr: '🔥 NIVEAU + ! ${gradeTitle(g)} (${sec}s/Q)',
        AppLanguage.es: '🔥 ¡SUBES! ${gradeTitle(g)} (${sec}s/P)',
        AppLanguage.it: '🔥 LIVELLO SU! ${gradeTitle(g)} (${sec}s/D)',
        AppLanguage.hi: '🔥 लेवल अप! ${gradeTitle(g)} (${sec}s/प्र)',
      });

  String get endlessUnlockedBanner => _pick({
        AppLanguage.ja: '👑 ∞ ENDLESS 突入！倍率×3.0〜 制限時間加速！',
        AppLanguage.en: '👑 ∞ ENDLESS! ×3.0+ Multiplier & Speedup!',
        AppLanguage.ko: '👑 ∞ ENDLESS 돌입! 배율×3.0~ 제한시간 가속!',
        AppLanguage.zh: '👑 ∞ 进入无尽模式！×3.0倍率 限时加速！',
        AppLanguage.fr: '👑 ∞ INFINI ! Multiplicateur ×3,0+ !',
        AppLanguage.es: '👑 ∞ ¡INFINITO! ¡Multiplicador ×3,0+!',
        AppLanguage.it: '👑 ∞ INFINITO! Moltiplicatore ×3,0+!',
        AppLanguage.hi: '👑 ∞ एंडलेस शुरू! ×3.0+ गुणक और तेज़ गति!',
      });

  String get shieldComboKept => _pick({
        AppLanguage.ja: 'コンボ維持',
        AppLanguage.en: 'COMBO KEPT',
        AppLanguage.ko: '콤보 유지',
        AppLanguage.zh: '连击保留',
        AppLanguage.fr: 'COMBO GARDÉ',
        AppLanguage.es: 'COMBO A SALVO',
        AppLanguage.it: 'COMBO SALVA',
        AppLanguage.hi: 'कॉम्बो सुरक्षित',
      });

  String get shieldLifeAndComboKept => _pick({
        AppLanguage.ja: 'ライフ＆コンボ維持',
        AppLanguage.en: 'LIFE & COMBO KEPT',
        AppLanguage.ko: '라이프 & 콤보 유지',
        AppLanguage.zh: '生命与连击保留',
        AppLanguage.fr: 'VIE & COMBO GARDÉS',
        AppLanguage.es: 'VIDA Y COMBO SALVOS',
        AppLanguage.it: 'VITA E COMBO SALVE',
        AppLanguage.hi: 'जीवन और कॉम्बो सुरक्षित',
      });

  String get timeLeftLabel => _pick({
        AppLanguage.ja: '残り時間',
        AppLanguage.en: 'TIME LEFT',
        AppLanguage.ko: '남은 시간',
        AppLanguage.zh: '剩余时间',
        AppLanguage.fr: 'TEMPS RESTANT',
        AppLanguage.es: 'TIEMPO',
        AppLanguage.it: 'TEMPO',
        AppLanguage.hi: 'शेष समय',
      });

  String get coinsEarnedLabel => _pick({
        AppLanguage.ja: '獲得コイン',
        AppLanguage.en: 'COINS',
        AppLanguage.ko: '획득 코인',
        AppLanguage.zh: '获得金币',
        AppLanguage.fr: 'PIÈCES',
        AppLanguage.es: 'MONEDAS',
        AppLanguage.it: 'MONETE',
        AppLanguage.hi: 'सिक्के मिले',
      });

  String get reachedRankLabel => _pick({
        AppLanguage.ja: '到達ランク',
        AppLanguage.en: 'RANK',
        AppLanguage.ko: '도달 랭크',
        AppLanguage.zh: '最高段位',
        AppLanguage.fr: 'RANG',
        AppLanguage.es: 'RANGO',
        AppLanguage.it: 'GRADO',
        AppLanguage.hi: 'रैंक',
      });

  String nextStageBtn(int nextStage) => _pick({
        AppLanguage.ja: 'NEXT STAGE ($nextStage) ▶',
        AppLanguage.en: 'NEXT STAGE ($nextStage) ▶',
        AppLanguage.ko: 'NEXT STAGE ($nextStage) ▶',
        AppLanguage.zh: '下一关 ($nextStage) ▶',
        AppLanguage.fr: 'NIVEAU SUIVANT ($nextStage) ▶',
        AppLanguage.es: 'SIGUIENTE ($nextStage) ▶',
        AppLanguage.it: 'PROSSIMO ($nextStage) ▶',
        AppLanguage.hi: 'अगला चरण ($nextStage) ▶',
      });

  String get stageSelectBtn => _pick({
        AppLanguage.ja: 'ステージ選択',
        AppLanguage.en: 'STAGES',
        AppLanguage.ko: '스테이지',
        AppLanguage.zh: '选择关卡',
        AppLanguage.fr: 'NIVEAUX',
        AppLanguage.es: 'NIVELES',
        AppLanguage.it: 'LIVELLI',
        AppLanguage.hi: 'चरण चुनें',
      });

  String get retryBtn => _pick({
        AppLanguage.ja: 'リトライ',
        AppLanguage.en: 'RETRY',
        AppLanguage.ko: '다시 하기',
        AppLanguage.zh: '重试',
        AppLanguage.fr: 'REJOUER',
        AppLanguage.es: 'REINTENTAR',
        AppLanguage.it: 'RIPROVA',
        AppLanguage.hi: 'पुनः प्रयास',
      });

  // Hint shown when few questions remain to clear the stage
  String stageClearHint(int remaining) => _pick({
        AppLanguage.ja: '${remaining}問でステージクリア！',
        AppLanguage.en: '${remaining} questions to clear stage',
        AppLanguage.ko: '${remaining}문제로 스테이지 클리어',
        AppLanguage.zh: '${remaining}题即可通关',
        AppLanguage.fr: 'Encore ${remaining} questions pour terminer le niveau',
        AppLanguage.es: 'Faltan ${remaining} preguntas para acabar la fase',
        AppLanguage.it: 'Ancora ${remaining} domande per completare il livello',
        AppLanguage.hi: '${remaining} प्रश्न बचे हैं चरण समाप्त करने के लिए',
      });

  String get timerLabel => _pick({
        AppLanguage.ja: '残り時間',
        AppLanguage.en: 'TIME LEFT',
        AppLanguage.ko: '남은 시간',
        AppLanguage.zh: '剩余时间',
        AppLanguage.fr: 'TEMPS RESTANT',
        AppLanguage.es: 'TIEMPO RESTANTE',
        AppLanguage.it: 'TEMPO RIMASTO',
        AppLanguage.hi: 'बचा समय',
      });

  String nextGradeHint(int remaining, int correctCount) => _pick({
        AppLanguage.ja: '次の学年まであと ${remaining} 問（現在 ${correctCount} 問突破）',
        AppLanguage.en: 'Next grade in ${remaining} questions (currently ${correctCount} passed)',
        AppLanguage.ko: '다음 학년까지 ${remaining}문제 남음 (현재 ${correctCount}문제 통과)',
        AppLanguage.zh: '距離下一學年還有 ${remaining} 題（目前已通過 ${correctCount} 題）',
        AppLanguage.fr: 'Prochain niveau dans ${remaining} questions (actuellement ${correctCount} réussies)',
        AppLanguage.es: 'Próximo nivel en ${remaining} preguntas (actualmente ${correctCount} superadas)',
        AppLanguage.it: 'Prossimo livello tra ${remaining} domande (attualmente ${correctCount} superate)',
        AppLanguage.hi: '${remaining} प्रश्न में अगली कक्षा (वर्तमान में ${correctCount} पास)',
      });


  String get tryAgainBtn => _pick({
        AppLanguage.ja: 'もう一度挑戦',
        AppLanguage.en: 'PLAY AGAIN',
        AppLanguage.ko: '다시 도전',
        AppLanguage.zh: '再来一局',
        AppLanguage.fr: 'REJOUER',
        AppLanguage.es: 'JUGAR DE NUEVO',
        AppLanguage.it: 'GIOCA ANCORA',
        AppLanguage.hi: 'फिर खेलें',
      });

  // ---------------------------------------------------------------------------
  // 問題トピックタグ＆解説文（多言語）
  // ---------------------------------------------------------------------------
  String compareExplanation({
    required String leftDisp,
    required String rightDisp,
    required bool leftIsLarger,
  }) {
    final op = leftIsLarger ? '>' : '<';
    return switch (lang) {
      AppLanguage.ja =>
        '正解は ${leftIsLarger ? "左" : "右"}が大きい ($leftDisp $op $rightDisp)',
      AppLanguage.en =>
        '${leftIsLarger ? "Left" : "Right"} is larger ($leftDisp $op $rightDisp)',
      AppLanguage.ko =>
        '${leftIsLarger ? "왼쪽" : "오른쪽"}이 더 큼 ($leftDisp $op $rightDisp)',
      AppLanguage.zh =>
        '${leftIsLarger ? "左边" : "右边"}更大 ($leftDisp $op $rightDisp)',
      AppLanguage.fr =>
        '${leftIsLarger ? "Gauche" : "Droite"} plus grand ($leftDisp $op $rightDisp)',
      AppLanguage.es =>
        '${leftIsLarger ? "Izquierda" : "Derecha"} mayor ($leftDisp $op $rightDisp)',
      AppLanguage.it =>
        '${leftIsLarger ? "Sinistra" : "Destra"} maggiore ($leftDisp $op $rightDisp)',
      AppLanguage.hi =>
        '${leftIsLarger ? "बायाँ" : "दायाँ"} बड़ा है ($leftDisp $op $rightDisp)',
    };
  }

  String topicTag(String key) => switch (key) {
        'fractions' => _pick({
            AppLanguage.ja: '分数の通分',
            AppLanguage.en: 'Fractions',
            AppLanguage.ko: '분수 비교',
            AppLanguage.zh: '分数通分',
            AppLanguage.fr: 'Fractions',
            AppLanguage.es: 'Fracciones',
            AppLanguage.it: 'Frazioni',
            AppLanguage.hi: 'भिन्न',
          }),
        'decimals' => _pick({
            AppLanguage.ja: '小数の乗法',
            AppLanguage.en: 'Decimals',
            AppLanguage.ko: '소수 곱셈',
            AppLanguage.zh: '小数乘法',
            AppLanguage.fr: 'Décimaux',
            AppLanguage.es: 'Decimales',
            AppLanguage.it: 'Decimali',
            AppLanguage.hi: 'दशमलव',
          }),
        'frac_dec' => _pick({
            AppLanguage.ja: '分数と小数',
            AppLanguage.en: 'Frac vs Dec',
            AppLanguage.ko: '분수와 소수',
            AppLanguage.zh: '分数与小数',
            AppLanguage.fr: 'Frac vs Déc',
            AppLanguage.es: 'Frac vs Dec',
            AppLanguage.it: 'Fraz vs Dec',
            AppLanguage.hi: 'भिन्न व दशमलव',
          }),
        'percent' => _pick({
            AppLanguage.ja: '割合バトル',
            AppLanguage.en: 'Percent',
            AppLanguage.ko: '백분율',
            AppLanguage.zh: '百分比',
            AppLanguage.fr: 'Pourcent',
            AppLanguage.es: 'Porcentaje',
            AppLanguage.it: 'Percentuale',
            AppLanguage.hi: 'प्रतिशत',
          }),
        'frac_ops' => _pick({
            AppLanguage.ja: '分数の乗除',
            AppLanguage.en: 'Frac × ÷',
            AppLanguage.ko: '분수 곱·나눗셈',
            AppLanguage.zh: '分数乘除',
            AppLanguage.fr: 'Frac × :',
            AppLanguage.es: 'Frac × :',
            AppLanguage.it: 'Fraz × :',
            AppLanguage.hi: 'भिन्न × ÷',
          }),
        'pi_est' => _pick({
            AppLanguage.ja: '円周率の概算',
            AppLanguage.en: 'Pi Approx',
            AppLanguage.ko: '원주율 근사',
            AppLanguage.zh: '圆周率估算',
            AppLanguage.fr: 'Approx Pi',
            AppLanguage.es: 'Aprox Pi',
            AppLanguage.it: 'Stima Pi',
            AppLanguage.hi: 'पाई अनुमान',
          }),
        'power_trap' => _pick({
            AppLanguage.ja: '累乗の罠',
            AppLanguage.en: 'Power Trap',
            AppLanguage.ko: '거듭제곱 함정',
            AppLanguage.zh: '乘方陷阱',
            AppLanguage.fr: 'Piège Puiss.',
            AppLanguage.es: 'Trampa Pot.',
            AppLanguage.it: 'Trappola Pot.',
            AppLanguage.hi: 'घात जाल',
          }),
        'neg_frac' => _pick({
            AppLanguage.ja: '負の分数',
            AppLanguage.en: 'Neg Fractions',
            AppLanguage.ko: '음의 분수',
            AppLanguage.zh: '负分数',
            AppLanguage.fr: 'Frac Nég.',
            AppLanguage.es: 'Frac Neg.',
            AppLanguage.it: 'Fraz Neg.',
            AppLanguage.hi: 'ऋण भिन्न',
          }),
        'signed_ops' => _pick({
            AppLanguage.ja: '正負の四則',
            AppLanguage.en: 'Signed Ops',
            AppLanguage.ko: '정수 사칙연산',
            AppLanguage.zh: '正负四则',
            AppLanguage.fr: 'Relatifs',
            AppLanguage.es: 'Signos',
            AppLanguage.it: 'Segni',
            AppLanguage.hi: 'चिह्न गणित',
          }),
        'distributive' => _pick({
            AppLanguage.ja: '分配法則',
            AppLanguage.en: 'Distributive',
            AppLanguage.ko: '분배법칙',
            AppLanguage.zh: '分配律',
            AppLanguage.fr: 'Distributivité',
            AppLanguage.es: 'Distributiva',
            AppLanguage.it: 'Distributiva',
            AppLanguage.hi: 'वितरण नियम',
          }),
        'exp_law' => _pick({
            AppLanguage.ja: '指数法則',
            AppLanguage.en: 'Exponent Law',
            AppLanguage.ko: '지수법칙',
            AppLanguage.zh: '幂法则',
            AppLanguage.fr: 'Lois Exposants',
            AppLanguage.es: 'Leyes Exp.',
            AppLanguage.it: 'Proprietà Pot.',
            AppLanguage.hi: 'घातांक नियम',
          }),
        'linear_fn' => _pick({
            AppLanguage.ja: '一次関数の値',
            AppLanguage.en: 'Linear Value',
            AppLanguage.ko: '일차함수 값',
            AppLanguage.zh: '一次函数值',
            AppLanguage.fr: 'Fonction Affine',
            AppLanguage.es: 'Función Lineal',
            AppLanguage.it: 'Funzione Lineare',
            AppLanguage.hi: 'रैखिक मान',
          }),
        'algebra_eval' => _pick({
            AppLanguage.ja: '文字式の値',
            AppLanguage.en: 'Algebra Eval',
            AppLanguage.ko: '식의 값',
            AppLanguage.zh: '代数式求值',
            AppLanguage.fr: 'Calcul Littéral',
            AppLanguage.es: 'Álgebra',
            AppLanguage.it: 'Calcolo Lett.',
            AppLanguage.hi: 'बीजगणित',
          }),
        'sqrt' => _pick({
            AppLanguage.ja: '平方根の大小',
            AppLanguage.en: 'Square Roots',
            AppLanguage.ko: '제곱근 비교',
            AppLanguage.zh: '平方根比较',
            AppLanguage.fr: 'Racines Carrées',
            AppLanguage.es: 'Raíces',
            AppLanguage.it: 'Radici',
            AppLanguage.hi: 'वर्गमूल',
          }),
        'expansion' => _pick({
            AppLanguage.ja: '展開公式',
            AppLanguage.en: 'Expansion',
            AppLanguage.ko: '곱셈 공식',
            AppLanguage.zh: '展开公式',
            AppLanguage.fr: 'Développement',
            AppLanguage.es: 'Desarrollo',
            AppLanguage.it: 'Sviluppo',
            AppLanguage.hi: 'विस्तार सूत्र',
          }),
        'factoring' => _pick({
            AppLanguage.ja: '因数分解',
            AppLanguage.en: 'Factoring',
            AppLanguage.ko: '인수분해',
            AppLanguage.zh: '因式分解',
            AppLanguage.fr: 'Factorisation',
            AppLanguage.es: 'Factorización',
            AppLanguage.it: 'Scomposizione',
            AppLanguage.hi: 'गुणनखंड',
          }),
        'powers' => _pick({
            AppLanguage.ja: '指数の感覚',
            AppLanguage.en: 'Big Powers',
            AppLanguage.ko: '거듭제곱 비교',
            AppLanguage.zh: '幂的大小',
            AppLanguage.fr: 'Puissances',
            AppLanguage.es: 'Potencias',
            AppLanguage.it: 'Potenze',
            AppLanguage.hi: 'बड़ी घातें',
          }),
        'trig' => _pick({
            AppLanguage.ja: '三角比',
            AppLanguage.en: 'Trig Ratios',
            AppLanguage.ko: '삼각비',
            AppLanguage.zh: '三角比',
            AppLanguage.fr: 'Trigonométrie',
            AppLanguage.es: 'Trigonometría',
            AppLanguage.it: 'Trigonometria',
            AppLanguage.hi: 'त्रिकोणमिति',
          }),
        'abs_sqrt' => _pick({
            AppLanguage.ja: '絶対値と根号',
            AppLanguage.en: 'Abs & Roots',
            AppLanguage.ko: '절댓값과 제곱근',
            AppLanguage.zh: '绝对值与根式',
            AppLanguage.fr: 'Valeur Absolue',
            AppLanguage.es: 'Valor Absoluto',
            AppLanguage.it: 'Valore Assoluto',
            AppLanguage.hi: 'निरपेक्ष मान',
          }),
        'cubic_formula' => _pick({
            AppLanguage.ja: '高1重要公式',
            AppLanguage.en: 'Cubic & Trig',
            AppLanguage.ko: '세제곱·삼각공식',
            AppLanguage.zh: '立方与三角公式',
            AppLanguage.fr: 'Formules Cubes',
            AppLanguage.es: 'Fórmulas Cúbicas',
            AppLanguage.it: 'Formule Cubi',
            AppLanguage.hi: 'घन व त्रिकोण',
          }),
        'logs' => _pick({
            AppLanguage.ja: '対数の大小',
            AppLanguage.en: 'Logarithms',
            AppLanguage.ko: '로그 비교',
            AppLanguage.zh: '对数比较',
            AppLanguage.fr: 'Logarithmes',
            AppLanguage.es: 'Logaritmos',
            AppLanguage.it: 'Logaritmi',
            AppLanguage.hi: 'लघुगणक',
          }),
        'def_int' => _pick({
            AppLanguage.ja: '定積分の計算',
            AppLanguage.en: 'Definite ∫',
            AppLanguage.ko: '정적분',
            AppLanguage.zh: '定积分',
            AppLanguage.fr: 'Intégrale Déf.',
            AppLanguage.es: 'Integral Def.',
            AppLanguage.it: 'Integrale Def.',
            AppLanguage.hi: 'निश्चित समाकलन',
          }),
        'radians' => _pick({
            AppLanguage.ja: '弧度法',
            AppLanguage.en: 'Radians',
            AppLanguage.ko: '호도법',
            AppLanguage.zh: '弧度制',
            AppLanguage.fr: 'Radians',
            AppLanguage.es: 'Radianes',
            AppLanguage.it: 'Radianti',
            AppLanguage.hi: 'रेडियन',
          }),
        'calc2_formula' => _pick({
            AppLanguage.ja: '数II重要公式',
            AppLanguage.en: 'Calc II Formula',
            AppLanguage.ko: '수II 핵심공식',
            AppLanguage.zh: '微积分公式',
            AppLanguage.fr: 'Formules Anal.',
            AppLanguage.es: 'Fórmulas Cálc.',
            AppLanguage.it: 'Formule Analisi',
            AppLanguage.hi: 'कलन सूत्र',
          }),
        'limits_const' => _pick({
            AppLanguage.ja: '極限と定数',
            AppLanguage.en: 'Limits & e, π',
            AppLanguage.ko: '극한과 상수',
            AppLanguage.zh: '极限与常数',
            AppLanguage.fr: 'Limites & e, π',
            AppLanguage.es: 'Límites y e, π',
            AppLanguage.it: 'Limiti ed e, π',
            AppLanguage.hi: 'सीमा और e, π',
          }),
        'calc3_formula' => _pick({
            AppLanguage.ja: '数III微積公式',
            AppLanguage.en: 'Calculus III',
            AppLanguage.ko: '미적분 공식',
            AppLanguage.zh: '高阶微积分',
            AppLanguage.fr: 'Dérivées & ∫',
            AppLanguage.es: 'Derivadas e ∫',
            AppLanguage.it: 'Derivate e ∫',
            AppLanguage.hi: 'अवकलन व समाकलन',
          }),
        _ => key,
      };

  /// 正誤判定モードの解説（8言語対応・正しい公式を併記）
  String formulaTip(String key, String formulaPreview) {
    final label = switch (key) {
      'neg_paren' => _pick({
          AppLanguage.ja: '負のカッコを外すと符号反転',
          AppLanguage.en: 'Distributing minus flips signs',
          AppLanguage.ko: '음수 괄호를 풀면 부호가 반전',
          AppLanguage.zh: '去负号括号时符号反转',
          AppLanguage.fr: 'Le signe - inverse les termes',
          AppLanguage.es: 'El signo - cambia los signos',
          AppLanguage.it: 'Il segno - cambia i segni',
          AppLanguage.hi: 'ऋण कोष्ठक खोलने पर चिह्न बदलते हैं',
        }),
      'distrib' => _pick({
          AppLanguage.ja: '分配法則は全ての項に掛ける',
          AppLanguage.en: 'Multiply every term inside',
          AppLanguage.ko: '분배법칙은 모든 항에 곱함',
          AppLanguage.zh: '分配律需乘以括号内每一项',
          AppLanguage.fr: 'Multiplier chaque terme',
          AppLanguage.es: 'Multiplica todos los términos',
          AppLanguage.it: 'Moltiplica tutti i termini',
          AppLanguage.hi: 'कोष्ठक के हर पद से गुणा करें',
        }),
      'exp_mul' => _pick({
          AppLanguage.ja: '係数も累乗し、指数は掛ける',
          AppLanguage.en: 'Raise coeff & multiply powers',
          AppLanguage.ko: '계수도 거듭제곱, 지수는 곱셈',
          AppLanguage.zh: '系数也要乘方，指数相乘',
          AppLanguage.fr: 'Élever coeff & multiplier exp.',
          AppLanguage.es: 'Eleva coef. y multiplica exp.',
          AppLanguage.it: 'Eleva coeff. e moltiplica esp.',
          AppLanguage.hi: 'गुणांक की घात व घातांक गुणा',
        }),
      'poly_sub' => _pick({
          AppLanguage.ja: 'マイナス×マイナスはプラス',
          AppLanguage.en: 'Minus × minus gives plus',
          AppLanguage.ko: '음수 × 음수는 양수',
          AppLanguage.zh: '负负得正，注意符号',
          AppLanguage.fr: 'Moins × moins donne plus',
          AppLanguage.es: 'Menos × menos da más',
          AppLanguage.it: 'Meno × meno fa più',
          AppLanguage.hi: 'ऋण × ऋण = धन',
        }),
      'sq_sum' => _pick({
          AppLanguage.ja: '真ん中の項 2ab を忘れない！',
          AppLanguage.en: 'Don\'t forget the middle +2ab!',
          AppLanguage.ko: '가운데 항 2ab를 잊지 마세요!',
          AppLanguage.zh: '别忘了中间项 2ab！',
          AppLanguage.fr: 'N\'oubliez pas le double produit 2ab !',
          AppLanguage.es: '¡No olvides el término 2ab!',
          AppLanguage.it: 'Non dimenticare il doppio prodotto 2ab!',
          AppLanguage.hi: 'मध्य पद 2ab न भूलें!',
        }),
      'sq_diff' => _pick({
          AppLanguage.ja: '(-b)² はプラス (+b²)',
          AppLanguage.en: '(-b)² is always positive (+b²)',
          AppLanguage.ko: '(-b)² 은 항상 양수 (+b²)',
          AppLanguage.zh: '(-b)² 恒为正 (+b²)',
          AppLanguage.fr: '(-b)² est toujours positif (+b²)',
          AppLanguage.es: '(-b)² siempre es positivo (+b²)',
          AppLanguage.it: '(-b)² è sempre positivo (+b²)',
          AppLanguage.hi: '(-b)² हमेशा धनात्मक (+b²)',
        }),
      'diff_sq' => _pick({
          AppLanguage.ja: '和と差の積：a² - b² = (a+b)(a-b)',
          AppLanguage.en: 'Difference of squares: (a+b)(a-b)',
          AppLanguage.ko: '합차 공식: (a+b)(a-b)',
          AppLanguage.zh: '平方差公式：(a+b)(a-b)',
          AppLanguage.fr: 'Identité: a² - b² = (a+b)(a-b)',
          AppLanguage.es: 'Diferencia de cuadrados: (a+b)(a-b)',
          AppLanguage.it: 'Differenza di quadrati: (a+b)(a-b)',
          AppLanguage.hi: 'वर्गों का अंतर: (a+b)(a-b)',
        }),
      'cube_sum' => _pick({
          AppLanguage.ja: '3乗公式は 3a²b + 3ab² が必要',
          AppLanguage.en: 'Cubic needs 3a²b + 3ab²',
          AppLanguage.ko: '세제곱 공식엔 3a²b + 3ab² 필요',
          AppLanguage.zh: '立方和展开需要 3a²b + 3ab²',
          AppLanguage.fr: 'Il faut 3a²b + 3ab²',
          AppLanguage.es: 'Faltan 3a²b + 3ab²',
          AppLanguage.it: 'Servono 3a²b + 3ab²',
          AppLanguage.hi: 'घन विस्तार में 3a²b + 3ab² ज़रूरी',
        }),
      'cube_diff' => _pick({
          AppLanguage.ja: '符号が交互に + - + - と変わる',
          AppLanguage.en: 'Signs alternate: + - + -',
          AppLanguage.ko: '부호가 + - + - 순으로 교대',
          AppLanguage.zh: '符号按 + - + - 交替',
          AppLanguage.fr: 'Les signes alternent : + - + -',
          AppLanguage.es: 'Signos alternados: + - + -',
          AppLanguage.it: 'I segni si alternano: + - + -',
          AppLanguage.hi: 'चिह्न एकांतर: + - + -',
        }),
      'sum_cubes' => _pick({
          AppLanguage.ja: 'a³+b³ の後ろは -ab',
          AppLanguage.en: 'Sum of cubes has -ab',
          AppLanguage.ko: 'a³+b³ 뒤쪽은 -ab',
          AppLanguage.zh: '立方和因式后半为 -ab',
          AppLanguage.fr: 'a³+b³ contient -ab',
          AppLanguage.es: 'a³+b³ lleva -ab',
          AppLanguage.it: 'a³+b³ ha -ab',
          AppLanguage.hi: 'a³+b³ में -ab होता है',
        }),
      'diff_cubes' => _pick({
          AppLanguage.ja: 'a³-b³ の後ろは +ab',
          AppLanguage.en: 'Diff of cubes has +ab',
          AppLanguage.ko: 'a³-b³ 뒤쪽은 +ab',
          AppLanguage.zh: '立方差因式后半为 +ab',
          AppLanguage.fr: 'a³-b³ contient +ab',
          AppLanguage.es: 'a³-b³ lleva +ab',
          AppLanguage.it: 'a³-b³ ha +ab',
          AppLanguage.hi: 'a³-b³ में +ab होता है',
        }),
      'trig_id' => _pick({
          AppLanguage.ja: '三角比の基本関係',
          AppLanguage.en: 'Pythagorean trig identity',
          AppLanguage.ko: '삼각비 기본 항등식',
          AppLanguage.zh: '三角恒等式',
          AppLanguage.fr: 'Identité trigonométrique',
          AppLanguage.es: 'Identidad trigonométrica',
          AppLanguage.it: 'Identità goniometrica',
          AppLanguage.hi: 'त्रिकोणमितीय सर्वसमिका',
        }),
      'add_thm' => _pick({
          AppLanguage.ja: '加法定理の符号に注意！',
          AppLanguage.en: 'Watch the addition formula sign!',
          AppLanguage.ko: '덧셈정리 부호 주의!',
          AppLanguage.zh: '注意和角公式符号！',
          AppLanguage.fr: 'Attention au signe !',
          AppLanguage.es: '¡Ojo al signo!',
          AppLanguage.it: 'Attenzione al segno!',
          AppLanguage.hi: 'जोड़ सूत्र के चिह्न पर ध्यान दें!',
        }),
      'log_rule' => _pick({
          AppLanguage.ja: '対数の基本性質・底の変換',
          AppLanguage.en: 'Log product / change-of-base law',
          AppLanguage.ko: '로그 성질 · 밑변환 공식',
          AppLanguage.zh: '对数运算与换底公式',
          AppLanguage.fr: 'Propriété des logarithmes',
          AppLanguage.es: 'Propiedad de logaritmos',
          AppLanguage.it: 'Proprietà dei logaritmi',
          AppLanguage.hi: 'लघुगणक का नियम',
        }),
      'calc_rule' => _pick({
          AppLanguage.ja: '微分・積分の基本公式',
          AppLanguage.en: 'Core calculus rule',
          AppLanguage.ko: '미분·적분 핵심 공식',
          AppLanguage.zh: '微积分核心公式',
          AppLanguage.fr: 'Formule clé d\'analyse',
          AppLanguage.es: 'Fórmula clave de cálculo',
          AppLanguage.it: 'Formula base di analisi',
          AppLanguage.hi: 'कलन का मुख्य सूत्र',
        }),
      _ => '',
    };
    return '$label ($formulaPreview)';
  }
}
