import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const TradeBotApp());

class TradeBotApp extends StatelessWidget {
  const TradeBotApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trade Bot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F1115),
        cardColor: const Color(0xFF181B22),
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _urlCtrl = TextEditingController(text: 'http://192.168.1.10:5123');
  String? _error;
  bool _loading = false;

  String? _currentCoin;
  String? _currentSince;
  List<double> _values = [];
  List<Map<String, dynamic>> _trades = [];
  List<Map<String, dynamic>> _coins = [];

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<dynamic> _get(String path) async {
    final base = _urlCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    final res = await http
        .get(Uri.parse('$base$path'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('$path -> HTTP ${res.statusCode}');
    }
    return jsonDecode(res.body);
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _get('/api/current_coin'),
        _get('/api/total_value_history?period=1d'),
        _get('/api/trade_history?period=1w'),
        _get('/api/coins'),
      ]);
      final cur = results[0] as Map<String, dynamic>?;
      final total = results[1] as List;
      final trades = results[2] as List;
      final coins = results[3] as List;

      setState(() {
        _currentCoin = cur?['symbol']?.toString() ?? 'None';
        _currentSince = cur?['datetime']?.toString();
        _values = total
            .map((e) => ((e['usd'] ?? 0) as num).toDouble())
            .toList();
        _trades =
            trades.cast<Map<String, dynamic>>().reversed.take(10).toList();
        _coins = coins.cast<Map<String, dynamic>>();
      });
    } catch (e) {
      setState(() => _error = 'Connect nahi ho saka: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trade Bot'),
        actions: [
          IconButton(
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            onPressed: _loading ? null : _refresh,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _card(
            child: TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Server URL',
                hintText: 'http://192.168.1.10:5123',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _refresh(),
            ),
          ),
          if (_error != null)
            _card(
              child: Text(_error!,
                  style: const TextStyle(color: Colors.redAccent)),
            ),
          _card(
            label: 'Current coin',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_currentCoin ?? '--',
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold)),
                if (_currentSince != null && _currentSince!.length >= 16)
                  Text('since ${_currentSince!.substring(0, 16)}',
                      style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          _card(
            label: 'Total value (USD), last 24h',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: CustomPaint(painter: _SparkPainter(_values)),
                ),
                const SizedBox(height: 8),
                Text(_values.isEmpty
                    ? '--'
                    : 'Latest: \$${_values.last.toStringAsFixed(2)}'),
              ],
            ),
          ),
          _card(
            label: 'Recent trades',
            child: _trades.isEmpty
                ? const Text('No trades yet',
                    style: TextStyle(color: Colors.grey))
                : Column(
                    children: _trades.map((t) {
                      final state = t['state']?.toString() ?? 'pending';
                      final ok = state == 'COMPLETE';
                      final dt = t['datetime']?.toString() ?? '';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(dt.length >= 16
                            ? dt.substring(0, 16).replaceAll('T', ' ')
                            : dt),
                        trailing: Text(state,
                            style: TextStyle(
                                color: ok
                                    ? Colors.greenAccent
                                    : Colors.redAccent)),
                      );
                    }).toList(),
                  ),
          ),
          _card(
            label: 'Coins',
            child: _coins.isEmpty
                ? const Text('No coins',
                    style: TextStyle(color: Colors.grey))
                : Column(
                    children: _coins
                        .map((c) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(c['symbol']?.toString() ?? ''),
                              trailing: c['is_current'] == true
                                  ? const Text('current',
                                      style: TextStyle(
                                          color: Colors.greenAccent))
                                  : null,
                            ))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card({String? label, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(label.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 12, letterSpacing: .5)),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> values;
  _SparkPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final span = (max - min) == 0 ? 1 : (max - min);
    final up = values.last >= values.first;
    final paint = Paint()
      ..color = up ? Colors.greenAccent : Colors.redAccent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i / (values.length - 1) * size.width;
      final y = size.height - ((values[i] - min) / span) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => old.values != values;
}
