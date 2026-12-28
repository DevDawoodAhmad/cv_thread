import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'invoice.dart';
import 'invoice_editor_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final _store = InvoiceStore();
  List<Invoice>? _invoices;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final invoices = await _store.load();
      if (mounted) setState(() => _invoices = invoices);
    } catch (error) {
      debugPrint('Could not load invoices: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  /// The next free number, such as INV-004.
  String get _nextNumber {
    var highest = 0;
    for (final invoice in _invoices!) {
      final digits = RegExp(r'\d+$').stringMatch(invoice.number);
      final value = int.tryParse(digits ?? '') ?? 0;
      if (value > highest) highest = value;
    }
    return 'INV-${(highest + 1).toString().padLeft(3, '0')}';
  }

  Future<void> _open([Invoice? invoice]) async {
    final last = _invoices!.isEmpty ? null : _invoices!.first;
    final now = DateTime.now();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => InvoiceEditorScreen(
          invoice:
          invoice ??
              Invoice(
                id: now.microsecondsSinceEpoch.toString(),
                number: _nextNumber,
                issued: now,
                due: now.add(const Duration(days: 14)),
                // Business details carry over from the last invoice.
                from: last?.from ?? '',
                currency: last?.currency ?? 'PKR',
              ),
        ),
      ),
    );
    await _reload();
  }

  Future<void> _delete(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${invoice.number}?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _store.delete(invoice.id);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final invoices = _invoices;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Invoices')),
      floatingActionButton: invoices == null
          ? null
          : FloatingActionButton.extended(
        onPressed: _open,
        icon: const Icon(Icons.add),
        label: const Text('New invoice'),
      ),
      body: _failed
          ? const Center(child: Text('Could not load your invoices.'))
          : invoices == null
          ? const Center(child: CircularProgressIndicator())
          : invoices.isEmpty
          ? const Center(child: Text('No invoices yet. Create your first one.'))
          : ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          for (final invoice in invoices)
            Card(
              color: AppColors.raisedSurface,
              child: ListTile(
                onTap: () => _open(invoice),
                title: Text(
                  invoice.client.isEmpty ? 'No client' : invoice.client,
                ),
                subtitle: Text(
                  '${invoice.number} · ${invoice.money(invoice.total)}\n'
                      '${invoice.paid ? 'Paid' : 'Due ${formatDate(invoice.due)}'}',
                  style: TextStyle(
                    color: invoice.paid
                        ? AppColors.primary
                        : AppColors.aiAccent,
                  ),
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Delete invoice',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(invoice),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
