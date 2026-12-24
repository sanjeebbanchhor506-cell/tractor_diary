import 'package:flutter/material.dart';
import 'db_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<Map<String, dynamic>> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    final cats = await DbHelper.instance.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _loading = false;
    });
  }

  Future<void> _showCategoryDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final nameCtrl =
        TextEditingController(text: isEdit ? existing['name'] : '');
    final rateCtrl = TextEditingController(
        text: isEdit ? (existing['rate_per_hour'] as num).toStringAsFixed(0) : '');
    final iconCtrl =
        TextEditingController(text: isEdit ? existing['icon'] : '🚜');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Category Edit karo' : 'Nayi Category Add karo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: iconCtrl,
                maxLength: 2,
                decoration: const InputDecoration(
                  labelText: 'Logo / Emoji',
                  hintText: '🚜 🌾 ⚙️ 🔧 🛠️',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rateCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Rate (₹ per hour)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final rate = double.tryParse(rateCtrl.text.trim()) ?? 0;
              final icon = iconCtrl.text.trim().isEmpty
                  ? '🚜'
                  : iconCtrl.text.trim();

              if (name.isEmpty || rate <= 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                      content: Text('Naam aur Rate sahi daalo')),
                );
                return;
              }

              if (isEdit) {
                await DbHelper.instance.updateCategory(
                  (existing['id'] as num).toInt(),
                  name,
                  rate,
                  icon,
                );
              } else {
                await DbHelper.instance.addCategory(name, rate, icon);
              }

              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) _loadCategories();
  }

  Future<void> _deleteCategory(Map<String, dynamic> cat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Category Delete karein?'),
        content: Text(
            'Kya aap "${cat['name']}" category delete karna chahte hain?\nPurane hisab par koi asar nahi padega.'),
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
      await DbHelper.instance.deleteCategory((cat['id'] as num).toInt());
      _loadCategories();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCategories,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Text(
                  'Rate Settings (Per Hour)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Yahan se har category ka rate change kar sakte hain. Naye kaam par yahi rate lagega.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),

                ..._categories.map((cat) {
                  final id = (cat['id'] as num).toInt();
                  final name = cat['name'] as String;
                  final rate = (cat['rate_per_hour'] as num).toDouble();
                  final icon = cat['icon'] as String? ?? '🚜';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.shade50,
                        child: Text(
                          icon,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '₹${rate.toStringAsFixed(0)} / hour',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () =>
                                _showCategoryDialog(existing: cat),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteCategory(cat),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 10),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  onPressed: () => _showCategoryDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Nayi Category Add karo',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 24),

                Card(
                  color: Colors.amber.shade50,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Note: Rate change karne se purane save kiye hue hisab nahi badlenge. Sirf aage wale naye kaam me naya rate lagega.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
