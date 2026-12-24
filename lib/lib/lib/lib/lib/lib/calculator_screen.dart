import 'package:flutter/material.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Normal Calculator
  String _display = '0';
  String _expression = '';

  // Rate Quick Calc
  final TextEditingController _minutesController = TextEditingController();
  final TextEditingController _rateController = TextEditingController();
  double _quickResult = 0;
  String _quickTimeText = '';

  void _onButtonTap(String value) {
    setState(() {
      if (value == 'C') {
        _display = '0';
        _expression = '';
      } else if (value == '⌫') {
        if (_display.length > 1) {
          _display = _display.substring(0, _display.length - 1);
        } else {
          _display = '0';
        }
      } else if (value == '=') {
        final result = _evaluate(_display);
        _expression = _display;
        _display = _formatNumber(result);
      } else if (value == '+' ||
          value == '−' ||
          value == '×' ||
          value == '÷' ||
          value == '.' ||
          value == '%') {
        if (_display == '0' && value != '.') {
          if (value == '%') {
            _display = '0%';
          } else {
            _display = value;
          }
        } else {
          _display += value;
        }
      } else {
        if (_display == '0') {
          _display = value;
        } else {
          _display += value;
        }
      }
    });
  }

  String _formatNumber(double n) {
    if (n == n.roundToDouble()) {
      return n.toStringAsFixed(0);
    }
    return n.toStringAsFixed(2);
  }

  double _evaluate(String expr) {
    try {
      // Replace symbols
      String e = expr
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-')
          .replaceAll(' ', '');

      // Handle percentage like 10% -> 0.1
      e = e.replaceAllMapped(RegExp(r'(\d+(\.\d+)?)%'), (m) {
        final num = double.parse(m.group(1)!);
        return (num / 100).toString();
      });

      return _Parser(e).parse();
    } catch (_) {
      return 0;
    }
  }

  void _quickCalculate() {
    final mins = double.tryParse(_minutesController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0;
    final amount = (mins / 60.0) * rate;

    final hrs = (mins ~/ 60);
    final remMins = (mins % 60).toStringAsFixed(0);

    setState(() {
      _quickResult = amount;
      _quickTimeText = '${hrs}h ${remMins}m';
    });
  }

  @override
  void dispose() {
    _minutesController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- RATE QUICK CALC ----------
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.timer, color: Colors.green),
                        SizedBox(width: 6),
                        Text(
                          'Rate Quick-Calc',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _minutesController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _quickCalculate(),
                            decoration: const InputDecoration(
                              labelText: 'Minutes',
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _rateController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _quickCalculate(),
                            decoration: const InputDecoration(
                              labelText: 'Rate (₹/hour)',
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E7D32),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _quickTimeText.isEmpty
                                ? 'Time: --'
                                : 'Time: $_quickTimeText',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${_quickResult.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.yellowAccent,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ---------- NORMAL CALCULATOR ----------
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _expression,
                    style: const TextStyle(color: Colors.white60, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text(
                      _display,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Buttons Grid
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.3,
              children: [
                _calcBtn('C', color: Colors.red.shade400, textColor: Colors.white),
                _calcBtn('⌫', color: Colors.orange.shade400, textColor: Colors.white),
                _calcBtn('%', color: Colors.grey.shade300),
                _calcBtn('÷', color: Colors.green.shade600, textColor: Colors.white),

                _calcBtn('7'),
                _calcBtn('8'),
                _calcBtn('9'),
                _calcBtn('×', color: Colors.green.shade600, textColor: Colors.white),

                _calcBtn('4'),
                _calcBtn('5'),
                _calcBtn('6'),
                _calcBtn('−', color: Colors.green.shade600, textColor: Colors.white),

                _calcBtn('1'),
                _calcBtn('2'),
                _calcBtn('3'),
                _calcBtn('+', color: Colors.green.shade600, textColor: Colors.white),

                _calcBtn('0'),
                _calcBtn('.'),
                _calcBtn('=', color: const Color(0xFF2E7D32), textColor: Colors.white),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _calcBtn(String label, {Color? color, Color? textColor}) {
    final isOp = ['+', '−', '×', '÷'].contains(label);
    final isNum = !isOp && label != 'C' && label != '⌫' && label != '=' && label != '%';

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color ??
            (isNum ? Colors.white : Colors.grey.shade200),
        foregroundColor: textColor ?? Colors.black87,
        elevation: isNum ? 1 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      onPressed: () => _onButtonTap(label),
      child: Text(
        label,
        style: TextStyle(
          fontSize: isOp || label == '=' ? 24 : 20,
          fontWeight: FontWeight.bold,
          color: textColor ??
              (isOp ? Colors.white : Colors.black87),
        ),
      ),
    );
  }
}

// ==========================================================
// SIMPLE EXPRESSION PARSER (BODMAS supported)
// ==========================================================
class _Parser {
  final String input;
  int pos = 0;

  _Parser(this.input);

  double parse() {
    final value = _parseExpression();
    return value;
  }

  double _parseExpression() {
    double left = _parseTerm();
    while (pos < input.length && (input[pos] == '+' || input[pos] == '-')) {
      final op = input[pos];
      pos++;
      final right = _parseTerm();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double _parseTerm() {
    double left = _parseFactor();
    while (pos < input.length && (input[pos] == '*' || input[pos] == '/')) {
      final op = input[pos];
      pos++;
      final right = _parseFactor();
      if (op == '*') {
        left *= right;
      } else {
        left = right == 0 ? 0 : left / right;
      }
    }
    return left;
  }

  double _parseFactor() {
    if (input[pos] == '-') {
      pos++;
      return -_parseFactor();
    }
    if (input[pos] == '+') {
      pos++;
      return _parseFactor();
    }
    final start = pos;
    while (pos < input.length &&
        (RegExp(r'[0-9.]').hasMatch(input[pos]))) {
      pos++;
    }
    final number = double.tryParse(input.substring(start, pos)) ?? 0;
    return number;
  }
}
