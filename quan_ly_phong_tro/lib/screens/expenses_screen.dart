import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/building_provider.dart';
import '../providers/expense_provider.dart';
import '../utils.dart';
import '../widgets.dart';
import 'building_screens.dart';

/// Chi phí vận hành (sửa chữa, vệ sinh, điện nước chung...) để tính lợi nhuận.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String month = monthKey(DateTime.now());

  Future<void> _edit(BuildContext c, {Expense? e}) async {
    final r = await showModalBottomSheet<Expense>(
      context: c,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ExpenseSheet(initial: e, buildingId: c.read<BuildingProvider>().currentId),
    );
    if (r == null || !c.mounted) return;
    await run(c, () => c.read<ExpenseProvider>().save(r), success: 'Đã lưu chi phí');
  }

  @override
  Widget build(BuildContext context) {
    final bp = context.watch<BuildingProvider>();
    final ep = context.watch<ExpenseProvider>();
    final list = ep.all.where((e) => bp.owns(e.buildingId) && e.month == month).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final total = list.fold<int>(0, (a, e) => a + e.amount);
    return Scaffold(
      appBar: appBarOf(context, 'Chi phí', actions: const [Padding(padding: EdgeInsets.only(right: 12), child: BuildingChip())]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm chi phí'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
          child: DropdownButtonFormField<String>(
            value: month,
            decoration: deco('Tháng'),
            items: [for (final m in lastMonths(12)) DropdownMenuItem(value: m, child: Text(monthLabel(m)))],
            onChanged: (v) => setState(() => month = v ?? month),
          ),
        ),
        AppCard(
          child: kv('Tổng chi phí tháng ${monthLabel(month)}', money(total), bold: true),
        ),
        if (list.isEmpty) SizedBox(height: 220, child: emptyState(context, Icons.payments_outlined, 'Chưa có chi phí trong tháng này')),
        for (final e in list)
          AppCard(
            onTap: () => _edit(context, e: e),
            child: Row(children: [
              iconBox(context, Icons.payments_outlined, 'orange', size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.category, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${fmtDate.format(e.date)}${e.note.isEmpty ? '' : ' • ${e.note}'}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                ]),
              ),
              Text(money(e.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await confirm(context, 'Xóa khoản chi này?', ok: 'Xóa') && context.mounted) {
                    await run(context, () => context.read<ExpenseProvider>().delete(e.id), success: 'Đã xóa');
                  }
                },
              ),
            ]),
          ),
      ]),
    );
  }
}

class _ExpenseSheet extends StatefulWidget {
  final Expense? initial;
  final String buildingId;
  const _ExpenseSheet({this.initial, required this.buildingId});
  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  final _key = GlobalKey<FormState>();
  late String _cat = widget.initial?.category ?? expenseCategories.first;
  late final _amount = TextEditingController(text: widget.initial?.amount.toString() ?? '');
  late final _note = TextEditingController(text: widget.initial?.note);
  late DateTime _date = widget.initial?.date ?? DateTime.now();

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.initial == null ? 'Thêm chi phí' : 'Sửa chi phí', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: expenseCategories.contains(_cat) ? _cat : expenseCategories.first,
              decoration: deco('Loại chi phí'),
              items: [for (final c in expenseCategories) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _cat = v ?? _cat),
            ),
            const SizedBox(height: 10),
            numField(_amount, 'Số tiền (đ)', min: 1),
            TextFormField(controller: _note, decoration: deco('Ghi chú')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text('Ngày chi: ${fmtDate.format(_date)}'),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (d != null) setState(() => _date = d);
              },
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                if (!_key.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  Expense(
                    id: widget.initial?.id ?? '',
                    buildingId: widget.initial?.buildingId.isNotEmpty == true ? widget.initial!.buildingId : widget.buildingId,
                    category: _cat,
                    note: _note.text.trim(),
                    amount: int.parse(_amount.text.trim()),
                    date: _date,
                  ),
                );
              },
              child: const Text('Lưu'),
            ),
          ]),
        ),
      ),
    );
  }
}
