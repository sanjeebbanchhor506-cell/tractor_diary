import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'db_helper.dart';

class NoteScreen extends StatefulWidget {
  const NoteScreen({super.key});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allCustomers = [];
  List<Map<String, dynamic>> _allEntries = [];
  List<Map<String, dynamic>> _categories = [];
  bool _loading = true;
  bool _onlyPending = false;
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final customers = await DbHelper.instance.getCustomers();
    final entries = await DbHelper.instance.getAllWorkEntries();
    final cats = await DbHelper.instance.getCategories();
    if (!mounted) return;
    setState(() {
      _allCustomers = customers;
      _allEntries = entries;
      _categories = cats;
      _loading = false;
    });
  }

  String _formatTime(int totalSeconds) {
    final hrs = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (hrs > 0) return '${hrs}h ${mins}m';
    if (mins > 0) return '${mins}m ${secs}s';
    return '${secs}s';
  }

  Future<Map<String, dynamic>> _buildCustomerSummary(
      Map<String, dynamic> customer) async {
    final cid = (customer['id'] as num).toInt();
    final cname = customer['name'] as String;
    final entries = await DbHelper.instance.getWorkEntriesByCustomer(cid);
    final paid = await DbHelper.instance.getTotalPaidByCustomer(cid);

    double totalAmount = 0;
    int totalSeconds = 0;
    for (final e in entries) {
      totalAmount += (e['total_amount'] as num?)?.toDouble() ?? 0.0;
      totalSeconds += (e['total_seconds'] as num?)?.toInt() ?? 0;
    }

    return {
      'id': cid,
      'name': cname,
      'entries': entries,
      'total_amount': totalAmount,
      'total_paid': paid,
      'pending': totalAmount - paid,
      'total_seconds': totalSeconds,
    };
  }

  Future<void> _openCustomerLedger(int customerId, String customerName) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerLedgerScreen(
          customerId: customerId,
          customerName: customerName,
        ),
      ),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Note / Hisab'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search + Filter
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Naam ya Date (YYYY-MM-DD) se dhoondo',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FilterChip(
                            label: const Text('Sirf Udhaar Wale'),
                            selected: _onlyPending,
                            onSelected: (val) {
                              setState(() => _onlyPending = val);
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<int?>(
                              value: _selectedCategoryId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Sab Category'),
                                ),
                                ..._categories.map((c) {
                                  return DropdownMenuItem<int?>(
                                    value: (c['id'] as num).toInt(),
                                    child: Text(c['name'] as String),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setState(() => _selectedCategoryId = val);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Customer List
                Expanded(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: _buildFilteredList(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final list = snapshot.data!;
                      if (list.isEmpty) {
                        return const Center(
                          child: Text(
                            'Koi hisab nahi mila',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final item = list[index];
                            final pending =
                                (item['pending'] as num).toDouble();
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(12),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFF2E7D32),
                                  child: Text(
                                    (item['name'] as String)
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                title: Text(
                                  item['name'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Text(
                                  'Kaam: ₹${(item['total_amount'] as num).toStringAsFixed(0)}  |  Diya: ₹${(item['total_paid'] as num).toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '₹${pending.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: pending > 0
                                            ? Colors.red
                                            : Colors.green,
                                      ),
                                    ),
                                    Text(
                                      pending > 0 ? 'Baaki' : 'Clear',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: pending > 0
                                            ? Colors.red
                                            : Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () => _openCustomerLedger(
                                  (item['id'] as num).toInt(),
                                  item['name'] as String,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Future<List<Map<String, dynamic>>> _buildFilteredList() async {
    final query = _searchController.text.trim().toLowerCase();
    final List<Map<String, dynamic>> result = [];

    for (final c in _allCustomers) {
      final cid = (c['id'] as num).toInt();
      final cname = (c['name'] as String).toLowerCase();

      // Name search match
      bool nameMatch = query.isEmpty || cname.contains(query);

      // Date search match (if query looks like date or matches any entry date)
      bool dateMatch = false;
      if (query.isNotEmpty && !nameMatch) {
        for (final e in _allEntries) {
          if ((e['customer_id'] as num).toInt() == cid) {
            final d = (e['date'] as String).toLowerCase();
            if (d.contains(query)) {
              dateMatch = true;
              break;
            }
          }
        }
      }

      if (!nameMatch && !dateMatch) continue;

      // Category filter check
      if (_selectedCategoryId != null) {
        final hasCat = _allEntries.any((e) =>
            (e['customer_id'] as num).toInt() == cid &&
            (e['category_id'] as num).toInt() == _selectedCategoryId);
        if (!hasCat) continue;
      }

      final summary = await _buildCustomerSummary(c);

      // Pending filter
      if (_onlyPending && (summary['pending'] as double) <= 0) continue;

      // If category filter is active, adjust totals to only that category
      if (_selectedCategoryId != null) {
        double catAmount = 0;
        int catSec = 0;
        final entries = (summary['entries'] as List<Map<String, dynamic>>);
        final filteredEntries = entries
            .where((e) =>
                (e['category_id'] as num).toInt() == _selectedCategoryId)
            .toList();
        for (final e in filteredEntries) {
          catAmount += (e['total_amount'] as num?)?.toDouble() ?? 0.0;
          catSec += (e['total_seconds'] as num?)?.toInt() ?? 0;
        }
        summary['total_amount'] = catAmount;
        summary['total_seconds'] = catSec;
        summary['pending'] = catAmount - (summary['total_paid'] as double);
      }

      result.add(summary);
    }

    result.sort((a, b) {
      final pa = (a['pending'] as double) > 0 ? 1 : 0;
      final pb = (b['pending'] as double) > 0 ? 1 : 0;
      if (pa != pb) return pb.compareTo(pa);
      return (a['name'] as String).compareTo(b['name'] as String);
    });

    return result;
  }
}

// ==========================================================
// CUSTOMER LEDGER SCREEN
// ==========================================================
class CustomerLedgerScreen extends StatefulWidget {
  final int customerId;
  final String customerName;

  const CustomerLedgerScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  List<Map<String, dynamic>> _entries = [];
  List<Map<String, dynamic>> _payments = [];
  double _totalWork = 0;
  double _totalPaid = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final entries =
        await DbHelper.instance.getWorkEntriesByCustomer(widget.customerId);
    final payments =
        await DbHelper.instance.getPaymentsByCustomer(widget.customerId);
    final paid =
        await DbHelper.instance.getTotalPaidByCustomer(widget.customerId);

    double work = 0;
    for (final e in entries) {
      work += (e['total_amount'] as num?)?.toDouble() ?? 0.0;
    }

    if (!mounted) return;
    setState(() {
      _entries = entries;
      _payments = payments;
      _totalWork = work;
      _totalPaid = paid;
      _loading = false;
    });
  }

  String _formatTime(int totalSeconds) {
    final hrs = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (hrs > 0) return '${hrs}h ${mins}m';
    if (mins > 0) return '${mins}m ${secs}s';
    return '${secs}s';
  }

  Future<void> _addPayment() async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String mode = 'Cash';

    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Paisa Mila (Payment)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount (₹)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: mode,
                decoration: const InputDecoration(
                  labelText: 'Mode',
                  border: OutlineInputBorder(),
                ),
                items: ['Cash', 'UPI', 'Bank']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => mode = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                final now = DateTime.now();
                final date =
                    '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
                await DbHelper.instance.addPayment(
                  customerId: widget.customerId,
                  date: date,
                  amount: amt,
                  mode: mode,
                  note: noteCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (res == true) _load();
  }

  Future<void> _deleteEntry(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry?'),
        content: const Text('Kya aap is kaam ka record delete karna chahte hain?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Nahi'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Haan, Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await DbHelper.instance.deleteWorkEntry(id);
      _load();
    }
  }

  Future<void> _shareWhatsApp() async {
    final pending = _totalWork - _totalPaid;
    final msg =
        'Namaste ${widget.customerName} ji,\n'
        'Total Kaam: ₹${_totalWork.toStringAsFixed(0)}\n'
        'Total Diya: ₹${_totalPaid.toStringAsFixed(0)}\n'
        'Baaki Paisa: ₹${pending.toStringAsFixed(0)}\n'
        '— Tractor Kaam Diary';

    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final pending = _totalWork - _totalPaid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.customerName),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareWhatsApp,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                // Summary Card
                Card(
                  color: const Color(0xFF2E7D32),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _sumItem('Total Kaam',
                            '₹${_totalWork.toStringAsFixed(0)}'),
                        _sumItem('Total Diya',
                            '₹${_totalPaid.toStringAsFixed(0)}'),
                        _sumItem(
                          'Baaki',
                          '₹${pending.toStringAsFixed(0)}',
                          color: pending > 0
                              ? Colors.yellowAccent
                              : Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _addPayment,
                  icon: const Icon(Icons.payments),
                  label: const Text('Paisa Mila (Payment Add karo)'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Kaam ka Record',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                if (_entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text('Abhi koi kaam record nahi hai'),
                    ),
                  )
                else
                  ..._entries.map((e) {
                    final id = (e['id'] as num).toInt();
                    final sec = (e['total_seconds'] as num).toInt();
                    final amt = (e['total_amount'] as num).toDouble();
                    final diesel = (e['diesel_cost'] as num?)?.toDouble() ?? 0;
                    final note = e['note'] as String? ?? '';

                    return Card(
                      child: ListTile(
                        title: Text(
                          '${e['category_name']} — ₹${amt.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Date: ${e['date']}  |  Time: ${_formatTime(sec)}'),
                            if (diesel > 0)
                              Text('Diesel: ₹${diesel.toStringAsFixed(0)}'),
                            if (note.isNotEmpty) Text('Note: $note'),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteEntry(id),
                        ),
                      ),
                    );
                  }),

                if (_payments.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Payment History',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  ..._payments.map((p) {
                    final amt = (p['amount'] as num).toDouble();
                    return Card(
                      color: Colors.green.shade50,
                      child: ListTile(
                        leading: const Icon(Icons.check_circle, color: Colors.green),
                        title: Text(
                          '₹${amt.toStringAsFixed(0)} (${p['mode']})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                            '${p['date']}${(p['note'] as String?)?.isNotEmpty == true ? ' — ${p['note']}' : ''}'),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }

  Widget _sumItem(String label, String value, {Color? color}) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color ?? Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
