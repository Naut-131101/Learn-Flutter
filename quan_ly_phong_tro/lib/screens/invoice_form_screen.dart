import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/invoice_provider.dart';
import '../providers/stay_provider.dart';
import '../services/billing.dart';
import '../utils.dart';
import '../widgets.dart';

/// Lập hóa đơn THÁNG cho một lượt thuê tháng (ngày/giờ được lập tự động khi trả phòng).
class InvoiceFormScreen extends StatefulWidget {
  final Stay? stay;
  const InvoiceFormScreen({super.key, this.stay});
  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _key = GlobalKey<FormState>();
  Stay? _stay;
  String _month = lastMonths().first;
  final _eOld = TextEditingController(text: '0');
  final _eNew = TextEditingController();
  final _wOld = TextEditingController(text: '0');
  final _wNew = TextEditingController();
  final _evn = TextEditingController();
  late final _service = TextEditingController(text: context.read<InvoiceProvider>().rates.service.toString());
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _stay = widget.stay;
    if (_stay != null) _loadOld();
  }

  @override
  void dispose() {
    for (final c in [_eOld, _eNew, _wOld, _wNew, _service, _evn]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Chỉ số cũ gợi ý = chỉ số mới của hóa đơn tháng gần nhất của phòng đó.
  Future<void> _loadOld() async {
    final s = _stay!;
    final last = await context.read<InvoiceProvider>().lastMonthly(s.id, s.roomId);
    if (!mounted || _stay?.id != s.id) return;
    setState(() {
      _eOld.text = (last?.elecNew ?? s.startElec).toString();
      _wOld.text = (last?.waterNew ?? s.startWater).toString();
    });
  }

  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _submit() async {
    if (_stay == null) {
      showMsg(context, 'Chọn phòng cần lập hóa đơn');
      return;
    }
    if (!_key.currentState!.validate()) return;
    final s = _stay!;
    final ip = context.read<InvoiceProvider>();
    final rates = ip.rates;
    final inv = Invoice(
      kind: 'monthly',
      roomId: s.roomId,
      roomName: s.roomName,
      buildingId: s.buildingId,
      stayId: s.id,
      repName: s.repName,
      rentalType: 'monthly',
      month: _month,
      guests: s.guests,
      roomPrice: s.price.month,
      elecOld: _i(_eOld),
      elecNew: _i(_eNew),
      waterOld: _i(_wOld),
      waterNew: _i(_wNew),
      elecRate: rates.elec,
      waterRate: rates.water,
      serviceFee: _i(_service),
      evnElec: _i(_evn),
      total: Billing.total(
        roomPrice: s.price.month,
        elecOld: _i(_eOld),
        elecNew: _i(_eNew),
        waterOld: _i(_wOld),
        waterNew: _i(_wNew),
        elecRate: rates.elec,
        waterRate: rates.water,
        serviceFee: _i(_service),
      ),
      dueDate: Billing.dueDate(_month, rates.dueDay),
    );
    if (rates.elecOverCap) {
      final ok = await confirm(
          context,
          'Giá điện ${money(rates.elec)}/kWh đang CAO HƠN giá trần ${money(rates.elecCap)}/kWh bạn đã nhập. '
          'Theo quy định, giá bán điện cho người thuê không được vượt giá nhà nước. Vẫn lập hóa đơn?',
          ok: 'Vẫn lập');
      if (!ok || !mounted) return;
    }
    if (inv.evnElec > 0 && inv.elecAmount > inv.evnElec) {
      final ok = await confirm(
          context,
          'Tiền điện thu của khách (${money(inv.elecAmount)}) đang lớn hơn hóa đơn điện EVN (${money(inv.evnElec)}). '
          'Vẫn lập hóa đơn?',
          ok: 'Vẫn lập');
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ip.createMonthly(inv);
      if (!mounted) return;
      showMsg(context, 'Đã lập hóa đơn');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMsg(context, e.toString());
      }
    }
  }

  Widget _idx(String label, TextEditingController c, {TextEditingController? oldC}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: deco(label),
          validator: (v) {
            final n = int.tryParse((v ?? '').trim());
            if (oldC == null) return n == null || n < 0 ? 'Nhập số nguyên ≥ 0' : null;
            return Billing.validateNew(int.tryParse(oldC.text.trim()) ?? 0, n);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final stays = context.watch<StayProvider>().active.where((s) => s.rentalType == 'monthly').toList();
    final rates = context.watch<InvoiceProvider>().rates;
    final total = _stay == null
        ? null
        : Billing.total(
            roomPrice: _stay!.price.month,
            elecOld: _i(_eOld),
            elecNew: _i(_eNew),
            waterOld: _i(_wOld),
            waterNew: _i(_wNew),
            elecRate: rates.elec,
            waterRate: rates.water,
            serviceFee: _i(_service),
          );

    return Scaffold(
      appBar: appBarOf(context, 'Lập hóa đơn tháng'),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<String>(
            value: stays.any((s) => s.id == _stay?.id) ? _stay!.id : null,
            decoration: deco('Phòng (đang thuê theo tháng)'),
            items: [
              for (final s in stays) DropdownMenuItem(value: s.id, child: Text('${s.roomName} • ${s.repName}')),
            ],
            onChanged: (id) {
              setState(() => _stay = stays.firstWhere((s) => s.id == id));
              _loadOld();
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _month,
            decoration: deco('Tháng'),
            items: [for (final m in lastMonths(12)) DropdownMenuItem(value: m, child: Text(monthLabel(m)))],
            onChanged: (v) => setState(() => _month = v ?? _month),
          ),
          const SizedBox(height: 14),
          if (_stay != null) kv('Tiền phòng (giá đã chốt)', money(_stay!.price.month)),
          const SizedBox(height: 8),
          Text('Điện (${money(rates.elec)}/số)', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _idx('Chỉ số cũ', _eOld)),
            const SizedBox(width: 10),
            Expanded(child: _idx('Chỉ số mới', _eNew, oldC: _eOld)),
          ]),
          Text('Nước (${money(rates.water)}/số)', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _idx('Chỉ số cũ', _wOld)),
            const SizedBox(width: 10),
            Expanded(child: _idx('Chỉ số mới', _wNew, oldC: _wOld)),
          ]),
          numField(_service, 'Phí dịch vụ (đ)', onChanged: (_) => setState(() {})),
          TextFormField(
            controller: _evn,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: deco('Tổng tiền điện trên hóa đơn EVN (không bắt buộc)', hint: 'Để đối chiếu, tránh thu vượt'),
          ),
          const SizedBox(height: 10),
          if (rates.elecOverCap)
            noteBox(context, 'red', Icons.warning_amber_rounded,
                Text('Giá điện ${money(rates.elec)}/kWh cao hơn giá trần ${money(rates.elecCap)}/kWh.'),
                margin: const EdgeInsets.only(bottom: 8)),
          if (_i(_evn) > 0 && _i(_eNew) >= _i(_eOld) && (_i(_eNew) - _i(_eOld)) * rates.elec > _i(_evn))
            noteBox(context, 'orange', Icons.info_outline,
                const Text('Tiền điện thu của khách đang lớn hơn hóa đơn EVN.'),
                margin: const EdgeInsets.only(bottom: 8)),
          AppCard(
            margin: EdgeInsets.zero,
            child: kv('Tổng cộng', total == null ? '—' : money(total), bold: true),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? 'Đang lưu...' : 'Lập hóa đơn')),
        ]),
      ),
    );
  }
}
