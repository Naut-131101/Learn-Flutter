import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/invoice_provider.dart';
import '../providers/stay_provider.dart';
import '../services/billing.dart';
import '../utils.dart';
import '../widgets.dart';
import 'guest_widgets.dart';

/// Trả phòng. Thuê ngày/giờ: tính tiền và lập hóa đơn luôn. Thuê tháng: kiểm tra hóa đơn còn nợ + cọc.
class CheckOutScreen extends StatefulWidget {
  final Stay stay;
  const CheckOutScreen({super.key, required this.stay});
  @override
  State<CheckOutScreen> createState() => _CheckOutScreenState();
}

class _CheckOutScreenState extends State<CheckOutScreen> {
  final DateTime _end = DateTime.now(); // chốt giờ trả phòng khi mở màn hình
  bool _paid = true;
  bool _saving = false;
  final _deduct = TextEditingController(text: '0');

  @override
  void dispose() {
    _deduct.dispose();
    super.dispose();
  }

  int get _ded => int.tryParse(_deduct.text.trim()) ?? 0;

  Future<void> _submit() async {
    final s = widget.stay;
    final sp = context.read<StayProvider>();
    final ip = context.read<InvoiceProvider>();
    final owed = ip.invoices.where((i) => i.stayId == s.id && !i.isPaid).fold<int>(0, (a, i) => a + i.total);
    final ded = _ded;
    if (ded < 0 || ded > s.deposit) {
      showMsg(context, 'Khấu trừ phải từ 0 đến tiền cọc (${money(s.deposit)})');
      return;
    }
    Invoice? inv;
    if (s.rentalType != 'monthly') {
      final ch = Billing.charge(s, _end);
      inv = Invoice(
        kind: 'stay',
        roomId: s.roomId,
        roomName: s.roomName,
        buildingId: s.buildingId,
        stayId: s.id,
        repName: s.repName,
        rentalType: s.rentalType,
        month: monthKey(_end),
        status: _paid ? 'paid' : 'unpaid',
        note: ch.note,
        guests: s.guests,
        roomPrice: ch.amount,
        total: ch.amount,
        dueDate: _end,
        paidDate: _paid ? _end : null,
        startAt: s.startAt,
        endAt: _end,
      );
    }
    if (!await confirm(context, 'Xác nhận trả phòng ${s.roomName}? Phòng sẽ chuyển sang "Chưa dọn".', ok: 'Trả phòng')) return;
    setState(() => _saving = true);
    try {
      final due = s.rentalType == 'monthly' ? owed : (_paid ? 0 : (inv?.total ?? 0));
      final net = s.deposit - ded - due;
      await sp.checkOut(s, _end, invoice: inv, deduction: ded, refund: net > 0 ? net : 0);
      if (!mounted) return;
      showMsg(context, 'Đã trả phòng ${s.roomName}');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMsg(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final ip = context.watch<InvoiceProvider>();
    final unpaid = ip.invoices.where((i) => i.stayId == s.id && !i.isPaid).toList();
    final unpaidTotal = unpaid.fold<int>(0, (a, i) => a + i.total);
    final monthly = s.rentalType == 'monthly';
    final ch = monthly ? null : Billing.charge(s, _end);

    return Scaffold(
      appBar: appBarOf(context, 'Trả phòng ${s.roomName}'),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            kv('Hình thức', rentalLabel(s.rentalType)),
            kv('Nhận phòng', fmtDateTime.format(s.startAt)),
            kv('Trả phòng', fmtDateTime.format(_end)),
            kv('Thời gian ở', durationText(_end.difference(s.startAt))),
            kv('Đại diện', s.repName),
            kv('Số khách', '${s.guests.length}'),
          ]),
        ),
        if (monthly) ...[
          if (unpaid.isNotEmpty)
            noteBox(
              context,
              'red',
              Icons.warning_amber_rounded,
              Text('Còn ${unpaid.length} hóa đơn chưa thanh toán (${money(unpaidTotal)}). '
                  'Nên thu đủ hoặc trừ vào tiền cọc trước khi trả phòng.'),
            ),
        ] else ...[
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tiền thuê', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(ch!.note),
              const Divider(),
              kv('Thành tiền', money(ch.amount), bold: true),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đã thu tiền'),
                value: _paid,
                onChanged: (v) => setState(() => _paid = v),
              ),
            ]),
          ),
        ],
        if (s.deposit > 0) ...[
          sectionTitle(context, 'Quyết toán tiền cọc'),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: _deduct,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: deco('Khấu trừ hư hỏng / vi phạm (đ)', hint: 'VD: 200000'),
              ),
              const SizedBox(height: 10),
              kv('Tiền cọc đã nhận', money(s.deposit)),
              kv('Khấu trừ', '- ${money(_ded)}'),
              kv(monthly ? 'Hóa đơn chưa thu' : 'Tiền thuê chưa thu', '- ${money(monthly ? unpaidTotal : (_paid ? 0 : ch!.amount))}'),
              const Divider(),
              Builder(builder: (_) {
                final due = monthly ? unpaidTotal : (_paid ? 0 : ch!.amount);
                final net = s.deposit - _ded - due;
                return kv(net >= 0 ? 'Hoàn lại khách' : 'Khách còn phải trả', money(net.abs()), bold: true);
              }),
            ]),
          ),
        ],
        sectionTitle(context, 'Khách trong phòng'),
        for (final g in s.guests) AppCard(child: guestTile(context, g, full: false)),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD93025)),
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.logout),
            label: Text(_saving ? 'Đang xử lý...' : 'Xác nhận trả phòng'),
          ),
        ),
      ]),
    );
  }
}
