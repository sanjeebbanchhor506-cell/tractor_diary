import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'timer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _categories = [];
  int _todaySeconds = 0;
  double _todayAmount = 0;
  double _totalPending = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _todayStr() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    final cats = await DbHelper.instance.getCategories();
    final entries = await DbHelper.instance.getAllWorkEntries();
    final customers = await DbHelper.instance.getCustomers();

    int todaySec = 0;
    double todayAmt = 0;
    double totalWorkAmount = 0;
    final String today = _todayStr();

    for (final e in entries) {
      final sec = (e['total_seconds'] as num?)?.toInt() ?? 0;
      final amt = (e['total_amount'] as num?)?.toDouble() ?? 0.0;
      totalWorkAmount += amt;
      if (e['date'] == today) {
        todaySec += sec;
        todayAmt += amt;
      }
    }

    double totalPaid = 0;
    for (final c in customers) {
      final cid = (c['id'] as num).toInt();
      totalPaid += await DbHelper.instance.getTotalPaidByCustomer(cid);
    }

    if (!mounted) return;
    setState(() {
      _categories = cats;
      _todaySeconds = todaySec;
      _todayAmount = todayAmt;
      _totalPending = totalWorkAmount - totalPaid;
      if (_totalPending < 0) _totalPending = 0;
      _loading = false;
    });
  }

  String _formatTime(int totalSeconds) {
    final hrs = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    if (hrs > 0) return '${hrs}h ${mins}m';
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tractor Kaam Diary'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  // Aaj ka Hisab Strip
                  Card(
                    color: const Color(0xFF2E7D32),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _summaryItem(
                            'Aaj Time',
                            _formatTime(_todaySeconds),
                            Icons.timer,
                          ),
                          _summaryItem(
                            'Aaj Kamai',
                            '₹${_todayAmount.toStringAsFixed(0)}',
                            Icons.currency_rupee,
                          ),
                          _summaryItem(
                            'Total Baaki',
                            '₹${_totalPending.toStringAsFixed(0)}',
                            Icons.account_balance_wallet,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Work',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _categories.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.15,
                    ),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final name = cat['name'] as String;
                      final rate = (cat['rate_per_hour'] as num).toDouble();
                      final icon = cat['icon'] as String? ?? '🚜';

                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TimerScreen(category: cat),
                              ),
                            );
                            _loadData();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  icon,
                                  style: const TextStyle(fontSize: 36),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${rate.toStringAsFixed(0)}/hr',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
