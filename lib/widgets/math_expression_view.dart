import 'package:material_ui/material_ui.dart';

/// ミニTeX記法（\frac, \sqrt, ^{}, _{}, \int, \lim, \sum, ギリシャ文字等）を
/// 外部パッケージなしで美しく描画する数式ウィジェット。
class MathExpressionView extends StatelessWidget {
  const MathExpressionView({
    super.key,
    required this.expression,
    this.fontSize = 26,
    this.color = Colors.white,
    this.accentColor = const Color(0xFF00F5D4),
    this.textAlign = TextAlign.center,
  });

  final String expression;
  final double fontSize;
  final Color color;
  final Color accentColor;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    // 長い等式（例: (a+b)³ = a³ + 3a²b + 3ab² + b³）はカード幅に収まるよう2段表示にする
    final eqIndex = expression.indexOf('=');
    final isLongEquation = eqIndex > 0 &&
        expression.length > 20 &&
        !expression.contains('\\sum_{k=1}^{n}');

    if (isLongEquation) {
      final lhs = expression.substring(0, eqIndex).trim();
      final rhs = expression.substring(eqIndex).trim();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _MathNodeRow(
              nodes: _MiniTexParser(lhs).parse(),
              fontSize: fontSize * 0.92,
              color: color,
              accentColor: accentColor,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _MathNodeRow(
              nodes: _MiniTexParser(rhs).parse(),
              fontSize: fontSize * 0.88,
              color: color,
              accentColor: accentColor,
            ),
          ),
        ],
      );
    }

    // 日本語を含む問題文（確率や比の説明など）は折り返し可能に表示
    final hasJapanese = RegExp(r'[\u3040-\u30FF\u4E00-\u9FFF]').hasMatch(expression);
    if (hasJapanese && !expression.contains('\\frac') && !expression.contains('^{')) {
      return Text(
        _replaceSymbols(expression),
        textAlign: textAlign,
        style: TextStyle(
          fontSize: fontSize * 0.72,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.35,
        ),
      );
    }

    final nodes = _MiniTexParser(expression).parse();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: _MathNodeRow(
        nodes: nodes,
        fontSize: fontSize,
        color: color,
        accentColor: accentColor,
      ),
    );
  }
}

sealed class _MathNode {}

class _TextNode extends _MathNode {
  _TextNode(this.text);
  final String text;
}

class _FractionNode extends _MathNode {
  _FractionNode(this.numerator, this.denominator);
  final List<_MathNode> numerator;
  final List<_MathNode> denominator;
}

class _SqrtNode extends _MathNode {
  _SqrtNode(this.content);
  final List<_MathNode> content;
}

class _ScriptNode extends _MathNode {
  _ScriptNode({this.base, this.sup, this.sub});
  final _MathNode? base;
  final List<_MathNode>? sup;
  final List<_MathNode>? sub;
}

class _BigOperatorNode extends _MathNode {
  _BigOperatorNode({
    required this.symbol,
    this.lower,
    this.upper,
    required this.stackVertically,
  });
  final String symbol;
  final List<_MathNode>? lower;
  final List<_MathNode>? upper;
  final bool stackVertically;
}

class _MiniTexParser {
  _MiniTexParser(this.input);
  final String input;
  int _pos = 0;

  List<_MathNode> parse({String? stopAt}) {
    final nodes = <_MathNode>[];
    final buffer = StringBuffer();

    void flushText() {
      if (buffer.isNotEmpty) {
        nodes.add(_TextNode(_replaceSymbols(buffer.toString())));
        buffer.clear();
      }
    }

    while (_pos < input.length) {
      final ch = input[_pos];
      if (stopAt != null && ch == stopAt) {
        _pos++;
        break;
      }

      if (ch == '\\') {
        flushText();
        final cmd = _readCommand();
        if (cmd == 'frac') {
          final num = _readGroup();
          final den = _readGroup();
          nodes.add(_FractionNode(num, den));
        } else if (cmd == 'sqrt') {
          final inner = _readGroup();
          nodes.add(_SqrtNode(inner));
        } else if (cmd == 'int') {
          final (sub, sup) = _readScripts();
          nodes.add(
            _BigOperatorNode(
              symbol: '∫',
              lower: sub,
              upper: sup,
              stackVertically: false,
            ),
          );
        } else if (cmd == 'sum') {
          final (sub, sup) = _readScripts();
          nodes.add(
            _BigOperatorNode(
              symbol: 'Σ',
              lower: sub,
              upper: sup,
              stackVertically: true,
            ),
          );
        } else if (cmd == 'lim') {
          final (sub, sup) = _readScripts();
          nodes.add(
            _BigOperatorNode(
              symbol: 'lim',
              lower: sub,
              upper: sup,
              stackVertically: true,
            ),
          );
        } else {
          final mapped = _commandSymbol(cmd);
          nodes.add(_TextNode(mapped));
        }
        continue;
      }

      if (ch == '^' || ch == '_') {
        flushText();
        final (sub, sup) = _readScripts();
        final prevBase = nodes.isNotEmpty ? nodes.removeLast() : null;
        if (prevBase is _TextNode && prevBase.text.length > 1) {
          // 最後の1文字または数字列の末尾だけに上付き/下付きを付ける
          final match = RegExp(r'^(.*?)([A-Za-z0-9\)\]|]+)$').firstMatch(prevBase.text);
          if (match != null && (match.group(1)?.isNotEmpty ?? false)) {
            nodes.add(_TextNode(match.group(1)!));
            nodes.add(
              _ScriptNode(
                base: _TextNode(match.group(2)!),
                sup: sup,
                sub: sub,
              ),
            );
            continue;
          }
        }
        nodes.add(_ScriptNode(base: prevBase, sup: sup, sub: sub));
        continue;
      }

      buffer.write(ch);
      _pos++;
    }

    flushText();
    return nodes;
  }

  String _readCommand() {
    _pos++; // skip '\'
    if (_pos >= input.length) return '';
    final first = input[_pos];
    if (!RegExp(r'[a-zA-Z]').hasMatch(first)) {
      _pos++;
      return first;
    }
    final start = _pos;
    while (_pos < input.length && RegExp(r'[a-zA-Z]').hasMatch(input[_pos])) {
      _pos++;
    }
    return input.substring(start, _pos);
  }

  List<_MathNode> _readGroup() {
    while (_pos < input.length && input[_pos] == ' ') {
      _pos++;
    }
    if (_pos < input.length && input[_pos] == '{') {
      _pos++;
      return parse(stopAt: '}');
    }
    if (_pos < input.length) {
      final ch = input[_pos];
      _pos++;
      return [_TextNode(_replaceSymbols(ch))];
    }
    return [];
  }

  (List<_MathNode>?, List<_MathNode>?) _readScripts() {
    List<_MathNode>? sub;
    List<_MathNode>? sup;
    for (var i = 0; i < 2; i++) {
      if (_pos < input.length && input[_pos] == '_') {
        _pos++;
        sub = _readGroup();
      } else if (_pos < input.length && input[_pos] == '^') {
        _pos++;
        sup = _readGroup();
      }
    }
    return (sub, sup);
  }

  String _commandSymbol(String cmd) {
    switch (cmd) {
      case 'times':
        return '×';
      case 'div':
        return '÷';
      case 'cdot':
        return '·';
      case 'pi':
        return 'π';
      case 'theta':
        return 'θ';
      case 'alpha':
        return 'α';
      case 'beta':
        return 'β';
      case 'circ':
        return '°';
      case 'infty':
        return '∞';
      case 'to':
        return '→';
      case 'sin':
      case 'sen':
      case 'cos':
      case 'tan':
      case 'tg':
      case 'log':
      case 'ln':
        return cmd;
      case '%':
        return '%';
      case ',':
        return ' ';
      default:
        return cmd;
    }
  }
}

String _replaceSymbols(String raw) {
  return raw.replaceAll(r'\%', '%').replaceAll(r'\,', ' ');
}

class _MathNodeRow extends StatelessWidget {
  const _MathNodeRow({
    required this.nodes,
    required this.fontSize,
    required this.color,
    required this.accentColor,
  });

  final List<_MathNode> nodes;
  final double fontSize;
  final Color color;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: nodes.map(_buildNode).toList(),
    );
  }

  Widget _buildNode(_MathNode node) {
    switch (node) {
      case _TextNode(:final text):
        return Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: color,
            height: 1.15,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );

      case _FractionNode(:final numerator, :final denominator):
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _MathNodeRow(
                    nodes: numerator,
                    fontSize: fontSize * 0.74,
                    color: color,
                    accentColor: accentColor,
                  ),
                ),
                Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _MathNodeRow(
                    nodes: denominator,
                    fontSize: fontSize * 0.74,
                    color: color,
                    accentColor: accentColor,
                  ),
                ),
              ],
            ),
          ),
        );

      case _SqrtNode(:final content):
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '√',
              style: TextStyle(
                fontSize: fontSize * 1.12,
                fontWeight: FontWeight.w700,
                color: accentColor,
                height: 1.0,
              ),
            ),
            Container(
              padding: const EdgeInsets.only(top: 2, left: 2, right: 3),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: accentColor.withValues(alpha: 0.9),
                    width: 2,
                  ),
                ),
              ),
              child: _MathNodeRow(
                nodes: content,
                fontSize: fontSize * 0.94,
                color: color,
                accentColor: accentColor,
              ),
            ),
          ],
        );

      case _ScriptNode(:final base, :final sup, :final sub):
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (base != null) _buildNode(base),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sup != null)
                  Padding(
                    padding: EdgeInsets.only(bottom: fontSize * 0.34, left: 1),
                    child: _MathNodeRow(
                      nodes: sup,
                      fontSize: fontSize * 0.58,
                      color: color,
                      accentColor: accentColor,
                    ),
                  ),
                if (sub != null)
                  Padding(
                    padding: EdgeInsets.only(top: fontSize * 0.28, left: 1),
                    child: _MathNodeRow(
                      nodes: sub,
                      fontSize: fontSize * 0.56,
                      color: color.withValues(alpha: 0.9),
                      accentColor: accentColor,
                    ),
                  ),
              ],
            ),
          ],
        );

      case _BigOperatorNode(
          :final symbol,
          :final lower,
          :final upper,
          :final stackVertically,
        ):
        if (stackVertically) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (upper != null)
                  _MathNodeRow(
                    nodes: upper,
                    fontSize: fontSize * 0.48,
                    color: color.withValues(alpha: 0.85),
                    accentColor: accentColor,
                  ),
                Text(
                  symbol,
                  style: TextStyle(
                    fontSize: symbol == 'lim' ? fontSize * 0.86 : fontSize * 1.15,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    height: 1.0,
                  ),
                ),
                if (lower != null)
                  _MathNodeRow(
                    nodes: lower,
                    fontSize: fontSize * 0.48,
                    color: color.withValues(alpha: 0.85),
                    accentColor: accentColor,
                  ),
              ],
            ),
          );
        }

        // ∫ with side limits
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                symbol,
                style: TextStyle(
                  fontSize: fontSize * 1.35,
                  fontWeight: FontWeight.w500,
                  color: accentColor,
                  height: 1.0,
                ),
              ),
              if (upper != null || lower != null)
                Padding(
                  padding: const EdgeInsets.only(left: 1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (upper != null)
                        _MathNodeRow(
                          nodes: upper,
                          fontSize: fontSize * 0.50,
                          color: color,
                          accentColor: accentColor,
                        ),
                      SizedBox(height: fontSize * 0.25),
                      if (lower != null)
                        _MathNodeRow(
                          nodes: lower,
                          fontSize: fontSize * 0.50,
                          color: color,
                          accentColor: accentColor,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
    }
  }
}
