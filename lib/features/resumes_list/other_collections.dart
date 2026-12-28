import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/daos/app_preferences_dao.dart';
import '../../data/local/app_database.dart';
import '../export/cover_letter_builder_screen.dart';
import '../invoice/invoice.dart';
import '../invoice/invoice_list_screen.dart';

/// Invoices and cover letters shown under the CVs in Collections.
class OtherCollections extends StatefulWidget {
  const OtherCollections({required this.active, super.key});

  /// True while the Collections tab is on screen.
  final bool active;

  @override
  State<OtherCollections> createState() => _OtherCollectionsState();
}

class _OtherCollectionsState extends State<OtherCollections> {
  List<Invoice> _invoices = const [];
  Map<String, String> _letters = const {};

  @override
  void didUpdateWidget(OtherCollections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _load();
  }

  Future<void> _load() async {
    try {
      final invoices = await InvoiceStore().load();
      final dao = AppPreferencesDao(await AppDatabase.instance.database);
      final letters = <String, String>{};
      for (final key in await coverLetterKeys(dao)) {
        final text = await dao.getString(key);
        if (text == null) continue;
        final draft = jsonDecode(text) as Map<String, dynamic>;
        if (draft.values.every((value) => '$value'.trim().isEmpty)) continue;
        final company = '${draft['company'] ?? ''}'.trim();
        letters[key] = company.isEmpty ? 'Cover letter' : company;
      }
      if (mounted) {
        setState(() {
          _invoices = invoices;
          _letters = letters;
        });
      }
    } catch (error) {
      debugPrint('Could not load collections: $error');
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => screen));
    await _load();
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.aiAccent,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _tile(IconData icon, String title, String subtitle, Widget screen) =>
      Card(
        color: AppColors.raisedSurface,
        child: ListTile(
          leading: Icon(icon, color: AppColors.aiAccent),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(screen),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading('Invoices'),
        if (_invoices.isEmpty) const Text('No invoices yet.'),
        for (final invoice in _invoices)
          _tile(
            Icons.receipt_long_outlined,
            invoice.client.isEmpty ? invoice.number : invoice.client,
            '${invoice.number} · ${invoice.money(invoice.total)}',
            const InvoiceListScreen(),
          ),
        _heading('Cover letters'),
        if (_letters.isEmpty) const Text('No cover letters yet.'),
        for (final letter in _letters.entries)
          _tile(
            Icons.mail_outline,
            letter.value,
            'Tap to edit and export',
            CoverLetterBuilderScreen(draftKey: letter.key),
          ),
      ],
    );
  }
}
