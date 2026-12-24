import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'db_helper.dart';

class TimerScreen extends StatefulWidget {
  final Map<String, dynamic> category;

  const TimerScreen({super.key, required this.category});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dieselController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  List<Map<String, dynamic>> _customers = [];
  String _date = '';
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _isPaused = false;
  bool _isStopped = false;
  bool _isSaved = false;

  double get _ratePerHour =>
      (widget.category['rate_per_hour'] as num).toDouble();

  double get _liveAmount => (_elapsedSeconds * _ratePerHour) / 3600.0;

  @override
  void initState() {
    super.initState();
    _date = _todayStr();
    _loadCustomers();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _nameController.dispose();
    _dieselController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _todayStr() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _loadCustomers() async {
    final list = await DbHelper.instance.getCustomers();
    if (!mounted) return;
    setState(() => _customers = list);
  }

  Future<void> _pickDate() async {
    final parts = _date.split('-');
    final initial = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date =
            '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  void _startTimer() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pehle customer ka naam daalo')),
      );
      return;
    }
    setState(() {
      _isRunning = true;
      _isPaused = false;
      _isStopped = false;
      _isSaved = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isPaused = true;
    });
  }

  void _resumeTimer() {
    setState(() {
      _isRunning = true;
      _isPaused = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isPaused = false;
      _isStopped = true;
    });
  }

  Future<void> _manualEntry() async {
    final controller = TextEditingController();
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Manual Time (Minutes)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutes daalo',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final m = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, m);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );

    if (minutes != null && minutes > 0) {
      setState(() {
        _elapsedSeconds = minutes * 60;
        _isStopped = true;
        _isRunning = false;
        _isPaused = false;
      });
    }
  }

  Future<int> _getOrCreateCustomer(String name) async {
    final trimmed = name.trim();
    for (final c in _customers) {
      if ((c['name'] as String).toLowerCase() == trimmed.toLowerCase()) {
        return (c['id'] as num).toInt();
      }
    }
    final newId = await DbHelper.instance.addCustomer(trimmed);
    await _loadCustomers();
    return newId;
  }

  Future<void> _saveEntry() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer ka naam daalo')),
      );
      return;
    }
    if (_elapsedSeconds <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Time 0 hai, pehle timer chalao')),
      );
      return;
    }

    final customerId = await _getOrCreateCustomer(name);
    final diesel = double.tryParse(_dieselController.text.trim()) ?? 0.0;
    final amount = _liveAmount;

    await DbHelper.instance.addWorkEntry(
      customerId: customerId,
      customerName: name,
      categoryId: (widget.category['id'] as num).toInt(),
      categoryName: widget.category['name'] as String,
      date: _date,
      totalSeconds: _elapsedSeconds,
      rateUsed: _ratePerHour,
      totalAmount: amount,
      dieselCost: diesel,
      note: _noteController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSaved = true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Hisab save ho gaya!')),
    );
  }

  Future<void> _shareWhatsApp() async {
    final name = _nameController.text.trim();
    final hrs = _elapsedSeconds ~/ 3600;
    final mins = (_elapsedSeconds % 3600) ~/ 60;
    final secs = _elapsedSeconds % 60;

    final msg =
        'Namaste $name ji,\n'
        'Kaam: ${widget.category['name']}\n'
        'Date: $_date\n'
        'Time: ${hrs}h ${mins}m ${secs}s\n'
        'Rate: ₹${_ratePerHour.toStringAsFixed(0)}/hour\n'
        'Total Paisa: ₹${_liveAmount.toStringAsFixed(2)}\n'
        '— Tractor Kaam Diary';

    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp open nahi ho paya')),
      );
    }
  }

  String _formatTimer(int totalSeconds) {
    final h = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final catName = widget.category['name'] as String;
    final catIcon = widget.category['icon'] as String? ?? '🚜';

    return Scaffold(
      appBar: AppBar(
        title: Text('$catIcon $catName'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Rate Info
          Card(
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.currency_rupee, color: Colors.green),
                  Text(
                    'Rate: ₹${_ratePerHour.toStringAsFixed(0)} / hour',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Customer Name
          TextField(
            controller: _nameController,
            enabled: !_isRunning && !_isPaused && !_isStopped,
            decoration: const InputDecoration(
              labelText: 'Customer ka Naam',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),

          // Purane Customers chips
          if (_customers.isNotEmpty && !_isRunning && !_isPaused && !_isStopped)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _customers.map((c) {
                  final n = c['name'] as String;
                  return ActionChip(
                    label: Text(n),
                    onPressed: () {
                      setState(() => _nameController.text = n);
                    },
                  );
                }).toList(),
              ),
            ),

          const SizedBox(height: 12),

          // Date picker
          InkWell(
            onTap: (!_isRunning && !_isPaused && !_isStopped) ? _pickDate : null,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(_date, style: const TextStyle(fontSize: 16)),
            ),
          ),

          const SizedBox(height: 20),

          // Timer Display
          Card(
            color: const Color(0xFF2E7D32),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
              child: Column(
                children: [
                  const Text(
                    'Time',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTimer(_elapsedSeconds),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Live Paisa',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${_liveAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.yellowAccent,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Control Buttons
          if (!_isRunning && !_isPaused && !_isStopped) ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
              ),
              onPressed: _startTimer,
              icon: const Icon(Icons.play_arrow),
              label: const Text(
                'START',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _manualEntry,
              icon: const Icon(Icons.edit_calendar),
              label: const Text('Manual Time Add karo'),
            ),
          ],

          if (_isRunning) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _pauseTimer,
                    icon: const Icon(Icons.pause),
                    label: const Text('PAUSE'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _stopTimer,
                    icon: const Icon(Icons.stop),
                    label: const Text('STOP'),
                  ),
                ),
              ],
            ),
          ],

          if (_isPaused) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _resumeTimer,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('RESUME'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _stopTimer,
                    icon: const Icon(Icons.stop),
                    label: const Text('STOP'),
                  ),
                ),
              ],
            ),
          ],

          if (_isStopped && !_isSaved) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _dieselController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Diesel Kharcha (optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.local_gas_station),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
              ),
              onPressed: _saveEntry,
              icon: const Icon(Icons.save),
              label: const Text(
                'SAVE HISAB',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],

          if (_isSaved) ...[
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
              ),
              onPressed: _shareWhatsApp,
              icon: const Icon(Icons.share),
              label: const Text('WhatsApp par Receipt bhejo'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Wapas Home par jao'),
            ),
          ],
        ],
      ),
    );
  }
}
