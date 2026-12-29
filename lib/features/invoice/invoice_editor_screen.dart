import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/theme/app_colors.dart';
import '../export/services/device_file_saver.dart';
import 'invoice.dart';
import 'invoice_pdf.dart';

class InvoiceEditorScreen extends StatefulWidget {
  const InvoiceEditorScreen({required this.invoice, super.key});

  final Invoice invoice;

  @override
  State<InvoiceEditorScreen> createState() => _InvoiceEditorScreenState();
}

class _ItemFields {
  _ItemFields([InvoiceItem? item])
      : made = item?.made,
        description = TextEditingController(text: item?.description),
        quantity = TextEditingController(text: _number(item?.quantity ?? 1)),
        price = TextEditingController(
          text: item == null ? '' : _number(item.price),
        );

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController price;
  DateTime? made;

  InvoiceItem get item => InvoiceItem(
    description.text.trim(),
    _parse(quantity.text),
    _parse(price.text),
    made,
  );

  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }
}

String _number(double value) =>
    value.toString().replaceAll(RegExp(r'\.0$'), '');

double _parse(String text) {
  final value = double.tryParse(text.replaceAll(',', '').trim()) ?? 0;
  return value.isFinite && value > 0 ? value : 0;
}

class _InvoiceEditorScreenState extends State<InvoiceEditorScreen> {
  late final _initial = widget.invoice;
  late final _numberField = TextEditingController(text: _initial.number);
  late final _from = TextEditingController(text: _initial.from);
  late final _to = TextEditingController(text: _initial.to);
  late final _currency = TextEditingController(text: _initial.currency);
  late final _discount = TextEditingController(
    text: _initial.discount == 0 ? '' : _number(_initial.discount),
  );
  late final _tax = TextEditingController(
    text: _initial.taxPercent == 0 ? '' : _number(_initial.taxPercent),
  );
  late final _notes = TextEditingController(text: _initial.notes);
  late final List<_ItemFields> _items = _initial.items.isEmpty
      ? [_ItemFields()]
      : _initial.items.map(_ItemFields.new).toList();
  late DateTime _issued = _initial.issued;
  late DateTime _due = _initial.due;
  late bool _paid = _initial.paid;
  bool _busy = false;

  /// What was last saved, to warn before changes are lost.
  late String _savedState;

  @override
  void initState() {
    super.initState();
    _savedState = jsonEncode(_invoice.toJson());
  }

  @override
  void dispose() {
    for (final controller in [
      _numberField,
      _from,
      _to,
      _currency,
      _discount,
      _tax,
      _notes,
    ]) {
      controller.dispose();
    }
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  Invoice get _invoice => Invoice(
    id: _initial.id,
    number: _numberField.text.trim(),
    issued: _issued,
    due: _due,
    from: _from.text.trim(),
    to: _to.text.trim(),
    currency: _currency.text.trim().toUpperCase(),
    items: [
      for (final fields in _items)
        if (fields.item.description.isNotEmpty) fields.item,
    ],
    discount: _parse(_discount.text),
    taxPercent: _parse(_tax.text),
    notes: _notes.text.trim(),
    paid: _paid,
  );

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Saves the invoice, then runs [next]. Ignores taps while busy.
  Future<void> _run(Future<void> Function(Invoice invoice) next) async {
    if (_busy) return;
    final invoice = _invoice;
    if (invoice.from.isEmpty || invoice.to.isEmpty || invoice.items.isEmpty) {
      _message('Add your details, the client and at least one item.');
      return;
    }
    setState(() => _busy = true);
    try {
      await InvoiceStore().save(invoice);
      if (mounted) {
        setState(() => _savedState = jsonEncode(invoice.toJson()));
      }
      await next(invoice);
    } catch (error) {
      _message('Something went wrong: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _fileName(Invoice invoice) =>
      '${invoice.number.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')}.pdf';

  Future<void> _preview(Invoice invoice) async {
    final bytes = await buildInvoicePdf(invoice);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(invoice.number)),
          body: PdfPreview(
            build: (_) => bytes,
            allowPrinting: false,
            allowSharing: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
          ),
        ),
      ),
    );
  }

  Future<void> _savePdf(Invoice invoice) async {
    final saved = await DeviceFileSaver.save(
      await buildInvoicePdf(invoice),
      _fileName(invoice),
      'application/pdf',
    );
    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Invoice saved'),
        action: DeviceFileSaver.canOpen
            ? SnackBarAction(
          label: 'Open',
          onPressed: () => DeviceFileSaver.open(saved, 'application/pdf'),
        )
            : null,
      ),
    );
  }

  Future<void> _share(Invoice invoice) async => DeviceFileSaver.share(
    await buildInvoicePdf(invoice),
    _fileName(invoice),
    'application/pdf',
  );

  Future<void> _pickDate(bool due) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: due ? _due : _issued,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      due ? _due = picked : _issued = picked;
      if (_due.isBefore(_issued)) _due = _issued;
    });
  }

  Widget _field(
      String label,
      TextEditingController controller, {
        IconData? icon,
        String? hint,
        int lines = 1,
        bool numeric = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 3,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: true,
          prefixIcon: icon == null ? null : Icon(icon, size: 20),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        ...children,
      ],
    ),
  );

  Widget _date(String label, DateTime value, bool due) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: AppColors.surface,
        elevation: 3,
        shadowColor: const Color(0x557A3E1D),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pickDate(due),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatDate(value),
                  style: const TextStyle(color: AppColors.primaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _itemCard(int index) {
    final item = _items[index];
    return Container(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.raisedSurface, width: 1.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Item ${index + 1}',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
              const Spacer(),
              Text(
                item.item.total.toStringAsFixed(2),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: 'Remove item',
                icon: const Icon(Icons.close, size: 18),
                onPressed: _items.length == 1
                    ? null
                    : () {
                  setState(() => _items.remove(item));
                  WidgetsBinding.instance.addPostFrameCallback(
                        (_) => item.dispose(),
                  );
                },
              ),
            ],
          ),
          _field('Description', item.description),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                item.made == null
                    ? 'Manufacturing date (optional)'
                    : 'MFG: ${formatDate(item.made!)}',
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: item.made ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null && mounted) {
                  setState(() => item.made = picked);
                }
              },
            ),
          ),
          Row(
            children: [
              Expanded(child: _field('Qty', item.quantity, numeric: true)),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _field('Unit price', item.price, numeric: true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.secondaryText)),
        Text(value, style: const TextStyle(color: AppColors.primaryText)),
      ],
    ),
  );

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your changes to this invoice are not saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final invoice = _invoice;
    final changed = jsonEncode(invoice.toJson()) != _savedState;
    return PopScope(
      canPop: !changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_numberField.text.isEmpty ? 'Invoice' : invoice.number),
          actions: [
            IconButton(
              tooltip: 'Preview',
              icon: const Icon(Icons.visibility_outlined),
              onPressed: _busy ? null : () => _run(_preview),
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: _busy ? null : () => _run(_share),
            ),
            TextButton(
              onPressed: () => _run((_) async => _message('Invoice saved')),
              child: const Text('Save'),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Column(
            children: [
              _section('Invoice details', [
                _field('Invoice number', _numberField, icon: Icons.tag),
                Row(
                  children: [
                    _date('Issue date', _issued, false),
                    const SizedBox(width: 10),
                    _date('Due date', _due, true),
                  ],
                ),
                _field(
                  'Currency',
                  _currency,
                  icon: Icons.payments_outlined,
                  hint: 'PKR, USD, EUR',
                ),
              ]),
              _section('From and to', [
                _field(
                  'Your business',
                  _from,
                  icon: Icons.storefront_outlined,
                  hint: 'Name, address, phone',
                  lines: 2,
                ),
                _field(
                  'Bill to',
                  _to,
                  icon: Icons.person_outline,
                  hint: 'Client name on the first line',
                  lines: 2,
                ),
              ]),
              _section('Items', [
                for (var i = 0; i < _items.length; i++) _itemCard(i),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(() => _items.add(_ItemFields())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
              ]),
              _section('Summary', [
                Row(
                  children: [
                    Expanded(
                      child: _field('Discount', _discount, numeric: true),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _field('Tax %', _tax, numeric: true)),
                  ],
                ),
                const SizedBox(height: 6),
                _amountRow('Subtotal', invoice.money(invoice.subtotal)),
                _amountRow('Discount', invoice.money(invoice.appliedDiscount)),
                _amountRow('Tax', invoice.money(invoice.tax)),
              ]),
              _section('Notes and status', [
                _field(
                  'Notes or payment details',
                  _notes,
                  hint: 'Bank account, thank-you message',
                  lines: 2,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Marked as paid'),
                  value: _paid,
                  onChanged: (value) => setState(() => _paid = value),
                ),
              ]),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(color: AppColors.secondaryText),
                      ),
                      FittedBox(
                        child: Text(
                          invoice.money(invoice.total),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  // The theme's full-width size cannot be used inside a Row.
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(150, 52),
                  ),
                  onPressed: _busy ? null : () => _run(_savePdf),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Save PDF'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}