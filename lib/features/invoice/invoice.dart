import 'dart:convert';

import '../../data/daos/app_preferences_dao.dart';
import '../../data/local/app_database.dart';

class InvoiceItem {
  const InvoiceItem(this.description, this.quantity, this.price, [this.made]);

  /// Manufacturing date, for products. Optional.
  final DateTime? made;

  final String description;
  final double quantity;
  final double price;

  double get total => roundMoney(quantity * price);
}

double roundMoney(double value) => (value * 100).round() / 100;

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';

class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.issued,
    required this.due,
    this.from = '',
    this.to = '',
    this.currency = 'PKR',
    this.items = const [],
    this.discount = 0,
    this.taxPercent = 0,
    this.notes = '',
    this.paid = false,
  });

  final String id;
  final String number;
  final DateTime issued;
  final DateTime due;

  /// Name, address and contact details, one per line.
  final String from;
  final String to;
  final String currency;
  final List<InvoiceItem> items;
  final double discount;
  final double taxPercent;
  final String notes;
  final bool paid;

  double get subtotal =>
      roundMoney(items.fold(0, (sum, item) => sum + item.total));
  double get appliedDiscount => discount > subtotal ? subtotal : discount;
  double get tax => roundMoney((subtotal - appliedDiscount) * taxPercent / 100);
  double get total => roundMoney(subtotal - appliedDiscount + tax);

  String get client => to.trim().split('\n').first;

  String money(double value) => '$currency ${value.toStringAsFixed(2)}';

  Map<String, Object> toJson() => {
    'id': id,
    'number': number,
    'issued': issued.toIso8601String(),
    'due': due.toIso8601String(),
    'from': from,
    'to': to,
    'currency': currency,
    'items': [
      for (final item in items)
        {
          'd': item.description,
          'q': item.quantity,
          'p': item.price,
          if (item.made != null) 'm': item.made!.toIso8601String(),
        },
    ],
    'discount': discount,
    'tax': taxPercent,
    'notes': notes,
    'paid': paid,
  };

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    id: json['id'] as String,
    number: json['number'] as String,
    issued: DateTime.parse(json['issued'] as String),
    due: DateTime.parse(json['due'] as String),
    from: json['from'] as String,
    to: json['to'] as String,
    currency: json['currency'] as String,
    items: [
      for (final item in json['items'] as List<dynamic>)
        InvoiceItem(
          item['d'] as String,
          (item['q'] as num).toDouble(),
          (item['p'] as num).toDouble(),
          DateTime.tryParse(item['m'] as String? ?? ''),
        ),
    ],
    discount: (json['discount'] as num).toDouble(),
    taxPercent: (json['tax'] as num).toDouble(),
    notes: json['notes'] as String,
    paid: json['paid'] as bool,
  );
}

/// Keeps invoices on the device, so no database migration is needed.
class InvoiceStore {
  static const _key = 'invoices';

  Future<AppPreferencesDao> get _dao async =>
      AppPreferencesDao(await AppDatabase.instance.database);

  /// Newest first.
  Future<List<Invoice>> load() async {
    final text = await (await _dao).getString(_key);
    if (text == null) return [];
    return [
      for (final json in jsonDecode(text) as List<dynamic>)
        Invoice.fromJson(json as Map<String, dynamic>),
    ];
  }

  Future<void> _write(List<Invoice> invoices) async => (await _dao).setString(
    _key,
    jsonEncode([for (final invoice in invoices) invoice.toJson()]),
  );

  Future<void> save(Invoice invoice) async {
    final all = await load();
    final index = all.indexWhere((other) => other.id == invoice.id);
    index < 0 ? all.insert(0, invoice) : all[index] = invoice;
    await _write(all);
  }

  Future<void> delete(String id) async =>
      _write((await load())..removeWhere((invoice) => invoice.id == id));
}
